import 'package:flutter/material.dart';
import '../../services/car/car_permissions.dart';
import '../../services/dongle/dongle_ble.dart';
import '../../services/dongle/dongle_settings.dart';

class AdapterWizardScreen extends StatefulWidget {
  const AdapterWizardScreen({super.key, required this.vehicleId});
  final String vehicleId;

  @override
  State<AdapterWizardScreen> createState() => _AdapterWizardScreenState();
}

class _AdapterWizardScreenState extends State<AdapterWizardScreen> {
  int _step = 0;
  bool _busy = false;
  String? _error;
  String? _adapterType;
  DonglePeripheral? _confirmed;
  String? _status;

  static const _types = ['AutoBrain BLE', 'SPP / BLE UART', 'WiFi'];

  Future<void> _next() async {
    if (_step == 0 && _adapterType == null) return;
    if (_step == 1) {
      await CarPermissions.ensure();
    }
    if (_step == 2) {
      await _scan();
      if (_confirmed == null) return;
    }
    if (_step == 3) {
      await _testConnection();
      if (_confirmed == null) return;
    }
    if (_step < 4) setState(() => _step++);
  }

  Future<void> _scan() async {
    setState(() {
      _busy = true;
      _error = null;
      _status = 'Scanning…';
    });
    try {
      final candidates = await DongleBle.scan();
      if (!mounted) return;
      final choice = await showDialog<DonglePeripheral>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text('Confirm adapter'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                for (final d in candidates)
                  ListTile(
                    title: Text(d.name),
                    subtitle: Text(d.deviceId),
                    onTap: () => Navigator.of(ctx).pop(d),
                  ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(),
              child: const Text('Cancel'),
            ),
          ],
        ),
      );
      if (choice != null) {
        setState(() {
          _confirmed = choice;
          _status = 'Confirmed ${choice.name}';
        });
      }
    } catch (e) {
      setState(() => _error = '$e');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _testConnection() async {
    final dev = _confirmed;
    if (dev == null) return;
    setState(() {
      _busy = true;
      _error = null;
      _status = 'Connecting…';
    });
    try {
      final info = await DongleBle.readDeviceInfo(dev.deviceId);
      final result = await DongleBle.sync(dev.deviceId);
      await DongleSettings.saveBleId(dev.deviceId);
      if (!mounted) return;
      setState(() {
        _status = 'Connected — ${info.model} ${info.firmwareVersion}; '
            '${result.trips.length} trip(s), DTC: ${result.dtc.isEmpty ? "none" : result.dtc}';
      });
    } catch (e) {
      if (mounted) setState(() => _error = '$e');
      return;
    } finally {
      if (mounted) setState(() => _busy = false);
    }
    if (mounted) setState(() => _step = 4);
  }

  void _finish() {
    Navigator.of(context).pop(true);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Adapter pairing wizard'),
        leading: _step > 0
            ? IconButton(
                icon: const Icon(Icons.arrow_back),
                onPressed: _busy ? null : () => setState(() => _step--),
              )
            : null,
      ),
      body: _busy
          ? const Center(child: CircularProgressIndicator())
          : Column(
              children: [
                _StepIndicator(currentStep: _step, totalSteps: 5),
                if (_error != null)
                  Padding(
                    padding: const EdgeInsets.all(8),
                    child: Text(
                      _error!,
                      style: TextStyle(
                        color: Theme.of(context).colorScheme.error,
                      ),
                    ),
                  ),
                Expanded(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.all(16),
                    child: _buildStep(),
                  ),
                ),
                SafeArea(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Row(
                      children: [
                        if (_step > 0 && _step < 4)
                          Expanded(
                            child: OutlinedButton(
                              onPressed: () => setState(() => _step--),
                              child: const Text('Back'),
                            ),
                          ),
                        if (_step > 0 && _step < 4) const SizedBox(width: 12),
                        Expanded(
                          child: _step == 4
                              ? FilledButton(
                                  onPressed: _finish,
                                  child: const Text('Done'),
                                )
                              : FilledButton(
                                  onPressed: _next,
                                  child: Text(
                                    _step == 3 ? 'Test connection' : 'Next',
                                  ),
                                ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
    );
  }

  Widget _buildStep() {
    switch (_step) {
      case 0:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Select adapter type'),
            const SizedBox(height: 8),
            for (final t in _types)
              ListTile(
                leading: const Icon(Icons.dns_outlined),
                title: Text(t),
                selected: _adapterType == t,
                trailing: _adapterType == t ? const Icon(Icons.check) : null,
                onTap: () => setState(() => _adapterType = t),
              ),
          ],
        );
      case 1:
        return const Text(
          'Grant Bluetooth, Location and Local Network permissions when prompted.',
        );
      case 2:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(_status ?? 'Scan for adapters'),
            const SizedBox(height: 8),
            if (_confirmed != null) Text('Confirmed: ${_confirmed!.name}'),
          ],
        );
      case 3:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(_status ?? 'Run connection test'),
            if (_confirmed != null) Text('Adapter: ${_confirmed!.name}'),
          ],
        );
      case 4:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Pairing successful'),
            const SizedBox(height: 8),
            Text(_status ?? ''),
          ],
        );
      default:
        return const SizedBox.shrink();
    }
  }
}

class _StepIndicator extends StatelessWidget {
  const _StepIndicator({required this.currentStep, required this.totalSteps});
  final int currentStep;
  final int totalSteps;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Row(
        children: List.generate(totalSteps, (i) {
          final isActive = i <= currentStep;
          return Expanded(
            child: Container(
              height: 4,
              margin: const EdgeInsets.symmetric(horizontal: 2),
              color: isActive ? scheme.primary : scheme.surfaceContainerHighest,
            ),
          );
        }),
      ),
    );
  }
}
