/// Edit build (AUT-675) — rename, reorder/add/remove photos, tweak what the
/// build shares. Replaces the old caption-only dialog on My Builds.
library;

import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/api_client.dart';
import '../../core/auth_state.dart';
import '../../core/config.dart';
import '../models.dart';
import '../social_api.dart';
import '../widgets/share_scope_picker.dart';

class _PhotoEntry {
  _PhotoEntry({this.id, this.url, this.bytes, this.name, this.mime});
  String? id;
  String? url;
  Uint8List? bytes;
  String? name;
  String? mime;
}

class EditBuildScreen extends StatefulWidget {
  const EditBuildScreen({super.key, required this.build});

  final SocialBuild build;

  @override
  State<EditBuildScreen> createState() => _EditBuildScreenState();
}

class _EditBuildScreenState extends State<EditBuildScreen> {
  static const _maxPhotos = 6;

  final _title = TextEditingController();
  final _caption = TextEditingController();
  final List<_PhotoEntry> _photos = [];
  late final ShareScopeState _scope;
  bool _saving = false;
  late bool _published;
  String? _shareLink;
  bool _creatingLink = false;

  @override
  void initState() {
    super.initState();
    _published = widget.build.isPublished;
    _title.text = widget.build.title ?? '';
    _caption.text = widget.build.caption ?? '';
    for (var i = 0; i < widget.build.photos.length; i++) {
      _photos.add(_PhotoEntry(
        id: i < widget.build.photoIds.length ? widget.build.photoIds[i] : null,
        url: widget.build.photos[i],
      ));
    }
    final s = widget.build.shareScope;
    _scope = ShareScopeState(
      allowPhotos: s['allow_photos'] ?? true,
      allowSpecs: s['allow_specs'] ?? true,
      allowMods: s['allow_mods'] ?? true,
      allowOdometer: s['allow_odometer'] ?? false,
      allowNotes: s['allow_notes'] ?? false,
    );
  }

  @override
  void dispose() {
    _title.dispose();
    _caption.dispose();
    super.dispose();
  }

  Future<void> _pickPhotos() async {
    if (_photos.length >= _maxPhotos) {
      _toast('Maximum $_maxPhotos photos.');
      return;
    }
    final files = await ImagePicker().pickMultiImage(
      maxWidth: 2048,
      imageQuality: 82,
    );
    if (files.isEmpty) return;
    try {
      for (final f in files) {
        if (_photos.length >= _maxPhotos) break;
        _photos.add(_PhotoEntry(
          bytes: await f.readAsBytes(),
          name: f.name,
          mime: (f.mimeType?.trim().isNotEmpty ?? false) ? f.mimeType! : 'image/jpeg',
        ));
      }
    } catch (_) {
      _toast('Could not read that photo. Try a different file.');
      return;
    }
    if (mounted) setState(() {});
  }

  /// Rotate a picked photo 90° clockwise so portrait shots that came in
  /// sideways display correctly (AUT-1946). Stored photos (URL only, no
  /// bytes) are skipped — the backend already bakes EXIF orientation on
  /// upload, so they render right-side up.
  Future<void> _rotatePhoto(int index) async {
    final entry = _photos[index];
    final src = entry.bytes;
    if (src == null) return;
    try {
      final rotated = await _rotateBytes90(src);
      setState(() {
        entry.bytes = rotated;
        entry.id = null; // force re-upload on save
      });
    } catch (_) {
      _toast('Could not rotate that photo.');
    }
  }

  static Future<Uint8List> _rotateBytes90(Uint8List bytes) async {
    final codec = await ui.instantiateImageCodec(bytes);
    final frame = await codec.getNextFrame();
    final src = frame.image;
    final recorder = ui.PictureRecorder();
    final canvas = ui.Canvas(recorder);
    final paint = ui.Paint()..filterQuality = ui.FilterQuality.high;
    canvas.translate(src.width.toDouble(), 0);
    canvas.rotate(0.5 * 3.141592653589793);
    canvas.drawImage(src, ui.Offset.zero, paint);
    final picture = recorder.endRecording();
    final out = await picture.toImage(src.height, src.width);
    final png = await out.toByteData(format: ui.ImageByteFormat.png);
    src.dispose();
    out.dispose();
    return png!.buffer.asUint8List();
  }

  Future<void> _save() async {
    setState(() => _saving = true);
    final api = SocialApi(context.read<AuthState>().api);
    try {
      final newIds = <String>[];
      for (final p in _photos) {
        if (p.id == null) {
          final uploaded =
              await api.uploadPhoto(p.bytes!, p.name ?? 'photo.jpg', p.mime!);
          newIds.add(uploaded.id);
        }
      }
      final photoIds = <String>[];
      for (final p in _photos) {
        photoIds.add(p.id ?? newIds.removeAt(0));
      }
      final updated = await api.updatePost(
        widget.build.id,
        title: _title.text.trim().isEmpty ? null : _title.text.trim(),
        caption: _caption.text.trim(), // "" clears, null would mean unchanged
        photoIds: photoIds,
        allowPhotos: _scope.allowPhotos,
        allowSpecs: _scope.allowSpecs,
        allowMods: _scope.allowMods,
        allowOdometer: _scope.allowOdometer,
        allowNotes: _scope.allowNotes,
      );
      // Apply the publish/unpublish toggle when it differs from the loaded
      // build (AUT-2155). updatePost already works on hidden builds, so the
      // status change and field edits land in one save.
      final saved = _published == widget.build.isPublished
          ? updated
          : await api.setBuildStatus(widget.build.id, _published);
      if (mounted) {
        Navigator.of(context).pop(saved);
        ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Build updated.')));
      }
    } on ApiException catch (e) {
      _toast(e.message);
    } catch (e) {
      _toast('Could not save: $e');
    }
    setState(() => _saving = false);
  }

  String _originBase() {
    final base = AppConfig.apiBase;
    return base.replaceFirst(RegExp(r'/api/v1/?$'), '');
  }

  Future<void> _createShareLink() async {
    setState(() => _creatingLink = true);
    try {
      final link = await SocialApi(context.read<AuthState>().api)
          .createShareLink(widget.build.id);
      if (!mounted) return;
      setState(() {
        _shareLink = '${_originBase()}${link.url}';
        _creatingLink = false;
      });
    } catch (e) {
      if (mounted) setState(() => _creatingLink = false);
      _toast('Could not create share link: $e');
    }
  }

  Future<void> _copyLink() async {
    final link = _shareLink;
    if (link == null) return;
    await Clipboard.setData(ClipboardData(text: link));
    _toast('Link copied to clipboard');
  }

  Future<void> _openLink() async {
    final link = _shareLink;
    if (link == null) return;
    final ok = await launchUrl(Uri.parse(link),
        mode: LaunchMode.externalApplication);
    if (!ok && mounted) {
      _toast('Could not open the link');
    }
  }

  void _toast(String message) {
    if (mounted) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(message)));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Edit build'),
        actions: [
          TextButton(
            onPressed: _saving ? null : _save,
            child: _saving
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2))
                : const Text('Save'),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          TextField(
            controller: _title,
            maxLength: 200,
            decoration: const InputDecoration(
              labelText: 'Project name',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _caption,
            maxLines: 3,
            maxLength: 1000,
            decoration: const InputDecoration(
              labelText: 'Caption',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 12),
          _photoEditor(),
          const SizedBox(height: 16),
          ShareScopePicker(scope: _scope, onChanged: () => setState(() {})),
          const SizedBox(height: 16),
          ListTile(
            leading: const Icon(Icons.visibility),
            title: const Text('Publish build'),
            subtitle: Text(
              'Visible in the Community Garage feed and shareable via link. '
              'Hide to keep the build but remove it from the feed.',
              style: TextStyle(
                  fontSize: 12,
                  color: Theme.of(context).colorScheme.onSurfaceVariant),
            ),
            trailing: Switch(
              value: _published,
              onChanged: (v) => setState(() => _published = v),
            ),
          ),
          const Divider(height: 24),
          _shareLinkSection(),
        ],
      ),
    );
  }

  Widget _shareLinkSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Share link',
            style: Theme.of(context).textTheme.titleSmall),
        const SizedBox(height: 4),
        Text('Anyone with the link can view this build.',
            style: TextStyle(
                fontSize: 12,
                color: Theme.of(context).colorScheme.onSurfaceVariant)),
        const SizedBox(height: 8),
        OutlinedButton.icon(
          onPressed: _published && !_creatingLink ? _createShareLink : null,
          icon: _creatingLink
              ? const SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(strokeWidth: 2))
              : const Icon(Icons.link),
          label: const Text('Create share link'),
        ),
        if (_shareLink != null) ...[
          const SizedBox(height: 8),
          SelectableText(_shareLink!,
              style: const TextStyle(fontSize: 12)),
          const SizedBox(height: 8),
          Row(
            children: [
              OutlinedButton.icon(
                onPressed: _copyLink,
                icon: const Icon(Icons.copy),
                label: const Text('Copy'),
              ),
              const SizedBox(width: 8),
              OutlinedButton.icon(
                onPressed: _openLink,
                icon: const Icon(Icons.open_in_new),
                label: const Text('Open'),
              ),
            ],
          ),
        ],
      ],
    );
  }

  Widget _photoEditor() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Photos (up to $_maxPhotos — drag to reorder)',
            style: Theme.of(context).textTheme.titleSmall),
        const SizedBox(height: 8),
        if (_photos.isEmpty)
          OutlinedButton.icon(
            onPressed: _pickPhotos,
            icon: const Icon(Icons.add_photo_alternate_outlined),
            label: const Text('Pick photos'),
          )
        else
          SizedBox(
            height: 96,
            child: ReorderableListView.builder(
              scrollDirection: Axis.horizontal,
              buildDefaultDragHandles: false,
              itemCount: _photos.length + (_photos.length < _maxPhotos ? 1 : 0),
              onReorder: (oldIndex, newIndex) {
                setState(() {
                  if (oldIndex < newIndex) newIndex -= 1;
                  final item = _photos.removeAt(oldIndex);
                  _photos.insert(newIndex, item);
                });
              },
              itemBuilder: (context, index) {
                if (index >= _photos.length) {
                  return Padding(
                    key: const ValueKey('add'),
                    padding: const EdgeInsets.only(right: 8),
                    child: InkWell(
                      onTap: _pickPhotos,
                      borderRadius: BorderRadius.circular(8),
                      child: Container(
                        width: 96,
                        height: 96,
                        decoration: BoxDecoration(
                          border: Border.all(
                              color: Theme.of(context).colorScheme.outline),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: const Icon(Icons.add),
                      ),
                    ),
                  );
                }
                final photo = _photos[index];
                return Padding(
                  key: ValueKey(index),
                  padding: const EdgeInsets.only(right: 8),
                  child: Stack(
                    children: [
                      ClipRRect(
                        borderRadius: BorderRadius.circular(8),
                        child: photo.bytes != null
                            ? Image.memory(photo.bytes!, width: 96, height: 96,
                                fit: BoxFit.cover)
                            : Image.network(photo.url!,
                                width: 96, height: 96, fit: BoxFit.cover,
                                errorBuilder: (_, __, ___) => Container(
                                    width: 96,
                                    height: 96,
                                    color: Colors.black12,
                                    child: const Icon(Icons.image))),
                      ),
                      Positioned(
                        top: 2,
                        right: 2,
                        child: InkWell(
                          onTap: () => setState(() => _photos.removeAt(index)),
                          child: const CircleAvatar(
                            radius: 10,
                            backgroundColor: Colors.black54,
                            child: Icon(Icons.close,
                                size: 14, color: Colors.white),
                          ),
                        ),
                      ),
                      Positioned(
                        top: 2,
                        left: 2,
                        child: InkWell(
                          onTap: () => _rotatePhoto(index),
                          child: const CircleAvatar(
                            radius: 10,
                            backgroundColor: Colors.black54,
                            child: Icon(Icons.rotate_90_degrees_ccw,
                                size: 14, color: Colors.white),
                          ),
                        ),
                      ),
                      Positioned(
                        bottom: 2,
                        right: 2,
                        child: ReorderableDragStartListener(
                          index: index,
                          child: const CircleAvatar(
                            radius: 10,
                            backgroundColor: Colors.black54,
                            child: Icon(Icons.drag_handle,
                                size: 14, color: Colors.white),
                          ),
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
      ],
    );
  }
}
