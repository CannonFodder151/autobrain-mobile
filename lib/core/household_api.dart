/// Household API client — thin mapper over [ApiClient] for the household
/// contract (AUT-404). Screens never touch the wire format; every call is
/// gated behind [AppConfig.householdsEnabled] at the UI layer.
library;

import '../core/api_client.dart';
import '../core/config.dart';
import 'models.dart';

class HouseholdApi {
  HouseholdApi(this._api);
  final ApiClient _api;

  /// Households the current user belongs to.
  Future<List<Household>> list() async {
    final data = await _api.get('/households') as List;
    return data.map((e) => Household.fromJson(e as Map<String, dynamic>)).toList();
  }

  /// Create a household.
  Future<Household> create({required String name}) async {
    final data = await _api.post('/households', {'name': name}) as Map<String, dynamic>;
    return Household.fromJson(data);
  }

  /// Members of [householdId].
  Future<List<HouseholdMember>> members(String householdId) async {
    final data = await _api.get('/households/$householdId/members') as List;
    return data.map((e) => HouseholdMember.fromJson(e as Map<String, dynamic>)).toList();
  }

  /// Invite [email] to [householdId] with [role] ('owner' or 'viewer').
  Future<HouseholdInvite> invite({
    required String householdId,
    required String email,
    required String role,
  }) async {
    final data = await _api.post(
      '/households/$householdId/members',
      {'email': email, 'role': role},
    ) as Map<String, dynamic>;
    return HouseholdInvite.fromJson(data);
  }

  /// Pending invites the current user has received.
  Future<List<HouseholdInvite>> invites() async {
    final data = await _api.get('/households/invites') as List;
    return data.map((e) => HouseholdInvite.fromJson(e as Map<String, dynamic>)).toList();
  }

  /// Accept invite [inviteId].
  Future<void> accept(String inviteId) async {
    await _api.post('/households/invites/$inviteId/accept');
  }

  /// Deny invite [inviteId].
  Future<void> deny(String inviteId) async {
    await _api.post('/households/invites/$inviteId/deny');
  }

  /// Remove member/invite [memberId] from [householdId].
  Future<void> removeMember(String householdId, String memberId) async {
    await _api.delete('/households/$householdId/members/$memberId');
  }

  /// Aggregate dashboard payload for [householdId]: member summary plus each
  /// member's vehicles with ownership attribution.
  Future<Map<String, dynamic>> dashboard(String householdId) async {
    return await _api.get('/households/$householdId/dashboard') as Map<String, dynamic>;
  }
}
