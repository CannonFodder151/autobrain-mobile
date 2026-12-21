import 'package:flutter/material.dart';

import '../core/models.dart';

const String coverageGenericLabel = 'Generic coverage';
const String coverageEnhancedLabel = 'Enhanced coverage';
const String coverageLimitedLabel = 'Limited coverage';

String coverageLabel(String tier) => switch (tier) {
      'enhanced' => coverageEnhancedLabel,
      'limited' => coverageLimitedLabel,
      _ => coverageGenericLabel,
    };

String coverageExplanation(String tier) => switch (tier) {
      'enhanced' =>
        'Verified manufacturer-specific data is available for this vehicle '
            'from a licensed source. Standard OBD-II data is also available.',
      'limited' =>
        'This vehicle is connected, but the requested enhanced data could '
            'not be loaded. Standard OBD-II data is still available.',
      _ => 'Standard OBD-II data only: live data, fault codes and VIN. '
          'Fault-code descriptions use a generic dictionary or pattern '
          'fallback, not manufacturer-specific data.',
    };

({String reason, String nextStep}) coverageReasonCopy(String? code) =>
    switch (code) {
      'adapter_unsupported' => (
          reason: 'The connected adaptor does not support the requested '
              'enhanced data.',
          nextStep: 'Continue with standard OBD-II data, or connect the '
              'AutoBrain OBD2 adaptor.',
        ),
      'firmware_unsupported' => (
          reason: 'The adaptor firmware does not support the requested '
              'enhanced data.',
          nextStep: 'Continue with standard OBD-II data, or check for an '
              'adaptor firmware update.',
        ),
      'make_not_covered' => (
          reason: 'Enhanced data is not available for this vehicle make.',
          nextStep: 'Continue with standard OBD-II data.',
        ),
      'model_year_not_covered' => (
          reason: 'Enhanced data is not available for this model year.',
          nextStep: 'Continue with standard OBD-II data.',
        ),
      'license_unavailable' => (
          reason: 'Enhanced data is not licensed for this vehicle or region.',
          nextStep: 'Continue with standard OBD-II data.',
        ),
      'module_no_response' => (
          reason: 'The requested vehicle module did not respond.',
          nextStep: 'Make sure the ignition is on, keep the adaptor '
              'connected, then try again.',
        ),
      'timeout' => (
          reason: 'The vehicle did not respond in time.',
          nextStep: 'Keep the ignition on, stay near the adaptor, then try '
              'again.',
        ),
      _ => (
          reason: 'Enhanced data is not available for this vehicle or request.',
          nextStep: 'Continue with standard OBD-II data.',
        ),
    };

String coverageDescriptionSourceLabel(String? source) => switch (source) {
      'manufacturer' => 'Manufacturer-specific source',
      'generic_dictionary' => 'Generic OBD-II dictionary',
      'generic_pattern_fallback' => 'Generic pattern fallback',
      _ => 'Not specified',
    };

IconData _tierIcon(String tier) => switch (tier) {
      'enhanced' => Icons.verified_outlined,
      'limited' => Icons.warning_amber_rounded,
      _ => Icons.info_outline,
    };

/// AUT-401 Phase 0 honest coverage badge + plain-language explanation.
///
/// Renders only server-provided coverage. Tiers: generic / enhanced / limited.
/// A limited state always shows the reason and a safe next step (no silent
/// fallback). Copy is store-safe: no "full coverage" or make-specific claims.
class CoverageNotice extends StatelessWidget {
  const CoverageNotice({super.key, required this.coverage});

  final CoverageInfo coverage;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final tier = coverage.tier;
    final color = switch (tier) {
      'enhanced' => Colors.green,
      'limited' => Colors.orange,
      _ => Colors.blueGrey,
    };
    final limitedReason = tier == 'limited'
        ? coverageReasonCopy(coverage.reasonCode)
        : null;
    final version = coverage.coverageVersion;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Wrap(
              spacing: 8,
              runSpacing: 6,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: color.withOpacity(0.16),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: color.withOpacity(0.5)),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(_tierIcon(tier), size: 14, color: color),
                      const SizedBox(width: 4),
                      Text(
                        coverageLabel(tier),
                        style: TextStyle(
                          color: color,
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ),
                if (version != null)
                  Text('Coverage version $version',
                      style: theme.textTheme.bodySmall),
              ],
            ),
            const SizedBox(height: 6),
            Text(coverageExplanation(tier), style: theme.textTheme.bodySmall),
            if (limitedReason != null) ...[
              const SizedBox(height: 6),
              Text('Reason: ${limitedReason.reason}',
                  style: theme.textTheme.bodySmall),
              const SizedBox(height: 2),
              Text('Next step: ${limitedReason.nextStep}',
                  style: theme.textTheme.bodySmall),
            ],
            if (coverage.descriptionSource != null) ...[
              const SizedBox(height: 4),
              Text(
                'Description source: '
                '${coverageDescriptionSourceLabel(coverage.descriptionSource)}',
                style: theme.textTheme.bodySmall,
              ),
            ],
          ],
        ),
      ),
    );
  }
}
