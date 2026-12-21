part of models;

/// Server-computed diagnostic coverage tier (AUT-401 Phase 0).
///
/// Contract: `{tier, reasonCode?, coverageVersion, descriptionSource?}`.
/// The client never infers a tier: [fromPayload] returns null when the server
/// does not provide a `coverage` object, preserving the existing generic flow.
class CoverageInfo {
  final String tier;
  final String? reasonCode;
  final String? coverageVersion;
  final String? descriptionSource;

  const CoverageInfo({
    required this.tier,
    this.reasonCode,
    this.coverageVersion,
    this.descriptionSource,
  });

  static const validTiers = {'generic', 'enhanced', 'limited'};

  factory CoverageInfo.fromJson(Map<String, dynamic> json) {
    final rawTier = (json['tier'] ?? '').toString().trim().toLowerCase();
    return CoverageInfo(
      tier: validTiers.contains(rawTier) ? rawTier : 'generic',
      reasonCode: _str(json['reasonCode'] ?? json['reason_code']),
      coverageVersion:
          _str(json['coverageVersion'] ?? json['coverage_version']),
      descriptionSource:
          _str(json['descriptionSource'] ?? json['description_source']),
    );
  }

  static String? _str(Object? value) {
    if (value == null) return null;
    final text = value.toString().trim();
    return text.isEmpty ? null : text;
  }

  /// Extracts the server-provided `coverage` object from a response payload.
  ///
  /// Handles a top-level `coverage` key on an object, a bare coverage object,
  /// an envelope (e.g. `{codes: [...], coverage: {...}}`), or list items such
  /// as diagnostic sessions.
  static CoverageInfo? fromPayload(Object? payload) {
    if (payload is Map) {
      final nested = payload['coverage'];
      if (nested is Map) {
        return CoverageInfo.fromJson(Map<String, dynamic>.from(nested));
      }
      if (payload['tier'] != null) {
        return CoverageInfo.fromJson(Map<String, dynamic>.from(payload));
      }
      for (final value in payload.values) {
        final found = fromPayload(value);
        if (found != null) return found;
      }
    } else if (payload is List) {
      for (final item in payload) {
        final found = fromPayload(item);
        if (found != null) return found;
      }
    }
    return null;
  }

  /// Fallback for Phase 0 when the per-vehicle coverage endpoint is not
  /// deployed yet: the versioned matrix is server-provided and declares
  /// generic-only rows (`enhancedCoverage: none`). Never infers enhanced.
  static CoverageInfo? fromMatrix(Object? payload) {
    if (payload is! Map) return null;
    final version = _str(
        payload['coverageVersion'] ?? payload['coverage_version']);
    final rows = payload['rows'];
    if (version == null || rows is! List) return null;
    final hasGeneric = rows.any((r) => r is Map && r['tier'] == 'generic');
    final hasEnhanced = rows.any((r) => r is Map && r['tier'] == 'enhanced');
    if (!hasGeneric || hasEnhanced) return null;
    return CoverageInfo(tier: 'generic', coverageVersion: version);
  }
}
