import 'package:flutter_test/flutter_test.dart';

import 'package:autobrain/core/models.dart';

void main() {
  test('Household.fromJson parses backend payload', () {
    final h = Household.fromJson(const {
      'id': 'h1',
      'name': 'Family Fleet',
      'owner_id': 'u1',
      'created_at': '2026-01-01T00:00:00Z',
    });
    expect(h.id, 'h1');
    expect(h.name, 'Family Fleet');
    expect(h.ownerId, 'u1');
    expect(h.createdAt, isNotNull);
  });

  test('HouseholdMember role getters', () {
    final owner = HouseholdMember.fromJson(const {
      'id': 'm1',
      'household_id': 'h1',
      'user_id': 'u1',
      'role': 'owner',
      'user_email': 'alice@example.com',
      'user_display_name': 'Alice',
    });
    expect(owner.isOwner, isTrue);
    expect(owner.isViewer, isFalse);

    final viewer = HouseholdMember.fromJson(const {
      'id': 'm2',
      'household_id': 'h1',
      'user_id': 'u2',
      'role': 'viewer',
      'user_email': 'bob@example.com',
    });
    expect(viewer.isOwner, isFalse);
    expect(viewer.isViewer, isTrue);
  });

  test('HouseholdInvite status getters', () {
    final pending = HouseholdInvite.fromJson(const {
      'id': 'i1',
      'household_id': 'h1',
      'household_name': 'Family Fleet',
      'email': 'bob@example.com',
      'role': 'viewer',
      'status': 'pending',
    });
    expect(pending.isPending, isTrue);

    final accepted = HouseholdInvite.fromJson(const {
      'id': 'i2',
      'household_id': 'h1',
      'household_name': 'Family Fleet',
      'email': 'bob@example.com',
      'role': 'viewer',
      'status': 'accepted',
    });
    expect(accepted.isPending, isFalse);
  });
}
