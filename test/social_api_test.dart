import 'package:flutter_test/flutter_test.dart';

import 'package:autobrain/core/api_client.dart';
import 'package:autobrain/community_garage/social_api.dart';

class _FakeApi extends ApiClient {
  _FakeApi() : super(null);

  Map<String, dynamic>? lastPatchBody;
  Map<String, dynamic>? lastSharePostBody;
  String? lastShareGetToken;

  @override
  Future<dynamic> get(String path,
      {Map<String, String>? query}) async {
    if (path.startsWith('/social/share/')) {
      lastShareGetToken = path.split('/').last;
      return {
        'id': 'post1', 'origin': 'remote',
        'share_scope': {'allow_photos': true, 'allow_mods': false},
      };
    }
    throw ApiException(404, path);
  }

  @override
  Future<dynamic> patch(String path,
      [Object? body, Map<String, String>? headers]) async {
    lastPatchBody = body as Map<String, dynamic>?;
    return {'id': path.split('/').last, 'origin': 'local'};
  }

  @override
  Future<dynamic> post(String path,
      [Object? body, Map<String, String>? headers]) async {
    if (path.contains('/share-link')) {
      lastSharePostBody = body != null
          ? Map<String, dynamic>.from(body as Map)
          : null;
      return {'token': 'tok123', 'url': '/social/share/tok123'};
    }
    return {};
  }
}

void main() {
  test('resolveShare fetches shared build by token', () async {
    final api = _FakeApi();
    final social = SocialApi(api);

    final post = await social.resolveShare('tok123');

    expect(api.lastShareGetToken, 'tok123');
    expect(post.id, 'post1');
    expect(post.isRemote, isTrue);
  });

  test('createShareLink posts to /social/posts/{id}/share-link', () async {
    final api = _FakeApi();
    final social = SocialApi(api);

    final result = await social.createShareLink('post1');

    expect(result.token, 'tok123');
    expect(result.url, '/social/share/tok123');
  });

  test('updatePost scopes accepted via share_scope when any allow flag set',
      () async {
    final api = _FakeApi();
    final social = SocialApi(api);

    await social.updatePost('post1', allowMods: true, title: 'New title');

    expect(api.lastPatchBody!['title'], 'New title');
    expect(api.lastPatchBody!['share_scope']['allow_mods'], isTrue);
    expect(api.lastPatchBody!.containsKey('share_scope'), isTrue);
  });
}
