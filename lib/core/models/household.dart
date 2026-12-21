part of models;

/// A household groups multiple vehicles under shared ownership so members can
/// view each other's cars on one aggregate dashboard.
class Household {
  final String id;
  final String name;
  final String ownerId;
  final DateTime? createdAt;

  const Household({
    required this.id,
    required this.name,
    required this.ownerId,
    this.createdAt,
  });

  factory Household.fromJson(Map<String, dynamic> j) => Household(
        id: j['id'] as String,
        name: j['name'] as String,
        ownerId: j['owner_id'] as String,
        createdAt: j['created_at'] == null
            ? null
            : DateTime.tryParse(j['created_at'] as String),
      );
}

/// A member of a household with an access role.
class HouseholdMember {
  final String id;
  final String householdId;
  final String userId;
  final String role; // 'owner' | 'viewer'
  final String? userEmail;
  final String? userDisplayName;
  final DateTime? joinedAt;

  const HouseholdMember({
    required this.id,
    required this.householdId,
    required this.userId,
    required this.role,
    this.userEmail,
    this.userDisplayName,
    this.joinedAt,
  });

  /// True when this member can manage the household and invite/remove others.
  bool get isOwner => role == 'owner';

  /// True when this member can only read household data.
  bool get isViewer => role == 'viewer';

  factory HouseholdMember.fromJson(Map<String, dynamic> j) => HouseholdMember(
        id: j['id'] as String,
        householdId: j['household_id'] as String,
        userId: j['user_id'] as String,
        role: j['role'] as String? ?? 'viewer',
        userEmail: j['user_email'] as String?,
        userDisplayName: j['user_display_name'] as String?,
        joinedAt: j['joined_at'] == null
            ? null
            : DateTime.tryParse(j['joined_at'] as String),
      );
}

/// A pending (or accepted/denied) invitation to join a household.
class HouseholdInvite {
  final String id;
  final String householdId;
  final String householdName;
  final String email;
  final String role; // 'owner' | 'viewer'
  final String status; // 'pending' | 'accepted' | 'denied'
  final String? invitedBy;
  final String? invitedByName;
  final DateTime? createdAt;

  const HouseholdInvite({
    required this.id,
    required this.householdId,
    required this.householdName,
    required this.email,
    required this.role,
    required this.status,
    this.invitedBy,
    this.invitedByName,
    this.createdAt,
  });

  bool get isPending => status == 'pending';

  factory HouseholdInvite.fromJson(Map<String, dynamic> j) => HouseholdInvite(
        id: j['id'] as String,
        householdId: j['household_id'] as String,
        householdName: j['household_name'] as String? ?? '',
        email: j['email'] as String,
        role: j['role'] as String? ?? 'viewer',
        status: j['status'] as String? ?? 'pending',
        invitedBy: j['invited_by'] as String?,
        invitedByName: j['invited_by_name'] as String?,
        createdAt: j['created_at'] == null
            ? null
            : DateTime.tryParse(j['created_at'] as String),
      );
}
