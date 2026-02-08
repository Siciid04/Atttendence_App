import 'package:supabase_flutter/supabase_flutter.dart';
import 'supabase_service.dart';
import '../models/profile.dart';

class AuthService {
  final _client = SupabaseService.client;

  Future<AuthResponse> signUp({
    required String email,
    required String password,
    required String fullName,
    required String role,
    String? subjectName,
  }) async {
    final response = await _client.auth.signUp(
      email: email,
      password: password,
      data: {
        'full_name': fullName,
        'role': role,
        'subject_name': subjectName?.trim().isEmpty == true ? null : subjectName?.trim(),
      },
    );

    return response;
  }

  bool isManager(Profile? profile) =>
      profile?.role == 'manager';

  bool isTeacher(Profile? profile) =>
      profile?.role == 'teacher';

  Future<void> updateProfile({String? fullName, String? subjectName}) async {
    final userId = SupabaseService.currentUserId;
    if (userId == null) return;

    final updates = <String, dynamic>{};
    if (fullName != null) updates['full_name'] = fullName.trim();
    if (subjectName != null) updates['subject_name'] = subjectName.trim().isEmpty ? null : subjectName.trim();
    if (updates.isEmpty) return;

    await _client.from('profiles').update(updates).eq('id', userId);
  }

  /// Manager can update any teacher's profile.
  Future<void> updateProfileForUser(String userId, {String? fullName, String? subjectName}) async {
    final updates = <String, dynamic>{};
    if (fullName != null) updates['full_name'] = fullName.trim();
    if (subjectName != null) updates['subject_name'] = subjectName.trim().isEmpty ? null : subjectName.trim();
    if (updates.isEmpty) return;

    await _client.from('profiles').update(updates).eq('id', userId);
  }

  /// Get all teachers (profiles with role=teacher).
  Future<List<Profile>> getTeachers() async {
    final response = await _client
        .from('profiles')
        .select()
        .eq('role', 'teacher')
        .order('full_name', ascending: true);

    return (response as List).map((json) => Profile.fromJson(json)).toList();
  }

  Future<AuthResponse> signIn({
    required String email,
    required String password,
  }) async {
    return await _client.auth.signInWithPassword(
      email: email,
      password: password,
    );
  }

  Future<void> signOut() async {
    await _client.auth.signOut();
  }

  Future<Profile?> getCurrentProfile() async {
    final userId = SupabaseService.currentUserId;
    if (userId == null) return null;

    final response = await _client
        .from('profiles')
        .select()
        .eq('id', userId)
        .maybeSingle();

    if (response == null) return null;
    return Profile.fromJson(response);
  }

  Stream<AuthState> get authStateChanges => _client.auth.onAuthStateChange;
}
