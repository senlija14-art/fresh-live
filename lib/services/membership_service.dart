
import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/membership_plan.dart';
import '../models/user_membership.dart';

class MembershipService {
  MembershipService._();

  static final MembershipService instance =
      MembershipService._();

  SupabaseClient get _db => Supabase.instance.client;

  Future<List<MembershipPlan>> getPlans() async {
    final result = await _db
        .from('membership_plans')
        .select()
        .eq('is_active', true)
        .order('price');

    return result
        .map((item) => MembershipPlan.fromMap(item))
        .toList();
  }

  Future<UserMembership?> getMyMembership() async {
    final user = _db.auth.currentUser;

    if (user == null) {
      throw Exception('Please login first');
    }

    final result = await _db
        .from('user_memberships')
        .select()
        .eq('user_id', user.id)
        .eq('is_active', true)
        .order('expires_at', ascending: false)
        .limit(1);

    if (result.isEmpty) return null;

    return UserMembership.fromMap(result.first);
  }
}
