/// Household API client — thin mapper over [ApiClient] for the PRD AUT-404
/// household contract (§7). Screens never touch the wire format.
library;

import '../core/api_client.dart';
import 'models.dart';

class HouseholdApi {
  HouseholdApi(this._api);
  final ApiClient _api;

  /// All households the caller owns.
  Future<List<Household>> households() async {
    final data = await _api.get('/households') as List;
    return data
        .map((e) => Household.fromJson(Map<String, dynamic>.from(e as Map)))
        .toList();
  }

  /// Creates a household. Requires garage tier (server enforces).
  Future<Household> createHousehold(String name) async {
    final data =
        await _api.post('/households', {'name': name}) as Map<String, dynamic>;
    return Household.fromJson(data);
  }

  /// Renames a household (owner only).
  Future<Household> renameHousehold(String id, String name) async {
    final data =
        await _api.patch('/households/$id', {'name': name}) as Map<String,
        dynamic>;
    return Household.fromJson(data);
  }

  /// Deletes a household (owner only; cascade members/links).
  Future<void> deleteHousehold(String id) => _api.delete('/households/$id');

  /// Links an owned vehicle to a household (owner only).
  Future<void> addVehicle(String householdId, String vehicleId) async =>
      await _api.post(
          '/households/$householdId/vehicles', {'vehicle_id': vehicleId});

  /// Unlinks a vehicle from a household (owner only).
  Future<void> removeVehicle(
          String householdId, String vehicleId) async =>
      await _api.delete(
          '/households/$householdId/vehicles/$vehicleId');

  /// Invites an existing account as viewer (generic 202, rate-limited).
  Future<void> inviteMember(String householdId, String email) async =>
      await _api.post(
          '/households/$householdId/members', {'email': email, 'role': 'viewer'});

  /// Members of a household (owner only; emails only to owner).
  Future<List<HouseholdMember>> members(String householdId) async {
    final data =
        await _api.get('/households/$householdId/members') as List;
    return data
        .map((e) => HouseholdMember.fromJson(
            Map<String, dynamic>.from(e as Map)))
        .toList();
  }

  /// Removes a member (owner) or leaves (self).
  Future<void> removeMember(String householdId, String memberId) async =>
      await _api.delete('/households/$householdId/members/$memberId');

  /// Pending household invites received by the current user.
  Future<List<HouseholdInvite>> invites() async {
    final data = await _api.get('/household-invites') as List;
    return data
        .map((e) => HouseholdInvite.fromJson(
            Map<String, dynamic>.from(e as Map)))
        .toList();
  }

  Future<void> acceptInvite(String inviteId) async =>
      await _api.post('/household-invites/$inviteId/accept');

  Future<void> denyInvite(String inviteId) async =>
      await _api.post('/household-invites/$inviteId/deny');

  /// Aggregate dashboard, optional inclusive date range `from`/`to` (YYYY-MM-DD).
  Future<HouseholdDashboard> dashboard(
      String householdId, {
        String? from,
        String? to,
      }) async {
    final query = <String, String>{};
    if (from != null && from.isNotEmpty) query['from'] = from;
    if (to != null && to.isNotEmpty) query['to'] = to;
    final data =
        await _api.get('/households/$householdId/dashboard', query: query) as Map<
        String,
        dynamic>;
    return HouseholdDashboard.fromJson(data);
  }

  /// Owner-only privacy-safe export bundle (application/zip).
  Future<List<int>> export(String householdId) async =>
      await _api.export('/households/$householdId/export');
}
