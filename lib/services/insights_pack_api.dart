import '../core/api_client.dart';
import '../core/models.dart';

/// Ownership insights pack API (AUT-1676).
///
/// Thin wrappers around [ApiClient]. The pack endpoint is feature-flagged
/// server-side (`INSIGHTS_PACK_ENABLED`); a 404/403 means the flag is off, which
/// callers handle gracefully rather than treating as a hard error.
class InsightsPackApi {
  InsightsPackApi(this.api);

  final ApiClient api;

  static const String _path = '/vehicles/{vehicle_id}/insights-pack';

  String _packPath(String vehicleId) =>
      _path.replaceAll('{vehicle_id}', Uri.encodeComponent(vehicleId));

  /// Fetches the ownership insights pack. Throws [ApiException] with status 404
  /// when the pack is disabled or unavailable, 403 when the account lacks access.
  Future<InsightsPack> getPack(String vehicleId) async {
    final data =
        await api.get(_packPath(vehicleId)) as Map<String, dynamic>;
    return InsightsPack.fromJson(data);
  }

  /// Downloads the PDF export: `GET /vehicles/{vehicle_id}/insights-pack/export?format=pdf`.
  Future<List<int>> exportPdf(String vehicleId) async {
    return await api.export('${_packPath(vehicleId)}/export?format=pdf');
  }

  /// Whether the pack is enabled for this vehicle/server, i.e. the endpoint did
  /// not answer 404/403. Used to hide the entry when the flag is off (AUT-1676).
  Future<bool> isEnabled(String vehicleId) async {
    try {
      await getPack(vehicleId);
      return true;
    } on ApiException catch (e) {
      return e.statusCode != 404 && e.statusCode != 403;
    } catch (_) {
      // Network/other failures: treat as unavailable so we never crash.
      return false;
    }
  }
}
