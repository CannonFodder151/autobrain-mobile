part of models;

/// A household groups owned vehicles under a single owner so invited viewers
/// can see a shared, read-only cost/maintenance dashboard (PRD AUT-404 §5).
class Household {
  final String id;
  final String name;
  final String ownerUserId;
  final DateTime createdAt;
  final DateTime updatedAt;
  /// Number of linked vehicles (server-provided where available).
  final int vehicleCount;
  /// Number of members (incl. pending invites) (server-provided where available).
  final int memberCount;

  const Household({
    required this.id,
    required this.name,
    required this.ownerUserId,
    required this.createdAt,
    required this.updatedAt,
    this.vehicleCount = 0,
    this.memberCount = 0,
  });

  factory Household.fromJson(Map<String, dynamic> j) => Household(
        id: j['id'] as String,
        name: j['name'] as String,
        ownerUserId: j['owner_user_id'] as String? ?? '',
        createdAt: _parseDateTime(j['created_at']) ?? DateTime.now(),
        updatedAt: _parseDateTime(j['updated_at']) ?? DateTime.now(),
        vehicleCount: (j['vehicle_count'] as num?)?.toInt() ?? 0,
        memberCount: (j['member_count'] as num?)?.toInt() ?? 0,
      );
}

/// A membership row in a household. The household owner is implied by
/// [Household.ownerUserId] and is not stored as a member row; members are
/// `viewer` (accepted) or `viewer` (pending) per PRD §5.
class HouseholdMember {
  final String id;
  final String userId;
  final String displayName;
  final String role;
  final String status;
  final DateTime? acceptedAt;

  const HouseholdMember({
    required this.id,
    required this.userId,
    required this.displayName,
    this.role = 'viewer',
    this.status = 'pending',
    this.acceptedAt,
  });

  bool get isPending => status == 'pending';
  bool get isAccepted => status == 'accepted';

  factory HouseholdMember.fromJson(Map<String, dynamic> j) => HouseholdMember(
        id: j['id'] as String,
        userId: j['user_id'] as String? ?? '',
        displayName: j['display_name'] as String? ?? '',
        role: (j['role'] as String?) ?? 'viewer',
        status: (j['status'] as String?) ?? 'pending',
        acceptedAt: _parseDateTime(j['accepted_at']),
      );
}

/// A pending household invite received by the current user (GET
/// /api/v1/household-invites).
class HouseholdInvite {
  final String id;
  final String householdId;
  final String householdName;
  final String email;
  final String status;
  final String? invitedBy;
  final DateTime createdAt;

  const HouseholdInvite({
    required this.id,
    required this.householdId,
    required this.householdName,
    required this.email,
    this.status = 'pending',
    this.invitedBy,
    required this.createdAt,
  });

  bool get isPending => status == 'pending';

  factory HouseholdInvite.fromJson(Map<String, dynamic> j) => HouseholdInvite(
        id: j['id'] as String,
        householdId: j['household_id'] as String,
        householdName: j['household_name'] as String? ?? '',
        email: j['email'] as String? ?? '',
        status: (j['status'] as String?) ?? 'pending',
        invitedBy: j['invited_by'] as String?,
        createdAt: _parseDateTime(j['created_at']) ?? DateTime.now(),
      );
}

/// Aggregate dashboard for a household (GET /api/v1/households/{id}/dashboard).
/// All monetary fields are raw server-rounded values (2 dp, half-up) per PRD §A9.
class HouseholdDashboard {
  final HouseholdDashboardTotals totals;
  final List<HouseholdMonthlySpend> monthly;
  final List<HouseholdVehicleSpend> vehicles;

  const HouseholdDashboard({
    required this.totals,
    required this.monthly,
    required this.vehicles,
  });

  factory HouseholdDashboard.fromJson(Map<String, dynamic> j) => HouseholdDashboard(
        totals: HouseholdDashboardTotals.fromJson(
            (j['totals'] as Map<String, dynamic>?) ?? {}),
        monthly: ((j['monthly'] as List?) ?? [])
            .map((e) => HouseholdMonthlySpend.fromJson(
                Map<String, dynamic>.from(e as Map)))
            .toList(),
        vehicles: ((j['vehicles'] as List?) ?? [])
            .map((e) => HouseholdVehicleSpend.fromJson(
                Map<String, dynamic>.from(e as Map)))
            .toList(),
      );
}

class HouseholdDashboardTotals {
  final double fuel;
  final double service;
  final double mods;
  final double tco;
  final double totalKm;

  const HouseholdDashboardTotals({
    required this.fuel,
    required this.service,
    required this.mods,
    required this.tco,
    required this.totalKm,
  });

  factory HouseholdDashboardTotals.fromJson(Map<String, dynamic> j) =>
      HouseholdDashboardTotals(
        fuel: (j['fuel'] as num?)?.toDouble() ?? 0,
        service: (j['service'] as num?)?.toDouble() ?? 0,
        mods: (j['mods'] as num?)?.toDouble() ?? 0,
        tco: (j['tco'] as num?)?.toDouble() ?? 0,
        totalKm: (j['total_km'] as num?)?.toDouble() ?? 0,
      );
}

class HouseholdMonthlySpend {
  final String month;
  final double fuel;
  final double service;
  final double mod;

  const HouseholdMonthlySpend({
    required this.month,
    required this.fuel,
    required this.service,
    required this.mod,
  });

  factory HouseholdMonthlySpend.fromJson(Map<String, dynamic> j) =>
      HouseholdMonthlySpend(
        month: j['month'] as String,
        fuel: (j['fuel'] as num?)?.toDouble() ?? 0,
        service: (j['service'] as num?)?.toDouble() ?? 0,
        mod: (j['mod'] as num?)?.toDouble() ?? 0,
      );
}

class HouseholdVehicleSpend {
  final String vehicleId;
  final String nickname;
  final double fuel;
  final double service;
  final double mods;
  final double tco;

  const HouseholdVehicleSpend({
    required this.vehicleId,
    required this.nickname,
    required this.fuel,
    required this.service,
    required this.mods,
    required this.tco,
  });

  factory HouseholdVehicleSpend.fromJson(Map<String, dynamic> j) =>
      HouseholdVehicleSpend(
        vehicleId: j['vehicle_id'] as String,
        nickname: j['nickname'] as String? ?? '',
        fuel: (j['fuel'] as num?)?.toDouble() ?? 0,
        service: (j['service'] as num?)?.toDouble() ?? 0,
        mods: (j['mods'] as num?)?.toDouble() ?? 0,
        tco: (j['tco'] as num?)?.toDouble() ?? 0,
      );
}

DateTime? _parseDateTime(dynamic v) {
  if (v == null || v is! String) return null;
  final trimmed = v.trim();
  if (trimmed.isEmpty) return null;
  try {
    return DateTime.parse(trimmed);
  } catch (_) {
    return null;
  }
}
