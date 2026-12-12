// T-045 real profile: public.profiles (own row, RLS) + rpc confirm_age. The server checks every username rule.
import 'package:supabase_flutter/supabase_flutter.dart';

import 'profile_remote.dart';

class SupabaseProfileRemote implements ProfileRemote {
  SupabaseProfileRemote(this._client);
  final SupabaseClient _client;

  static const _timeout = Duration(seconds: 30);

  String get _uid => _client.auth.currentUser?.id ?? (throw StateError('signed out'));

  @override
  Future<SocialProfile> load() async {
    final r = await _client
        .from('profiles')
        .select('username, age_confirmed_at, hide_map, hide_summits')
        .eq('id', _uid)
        .single()
        .timeout(_timeout);
    return SocialProfile(
      username: r['username'] as String?,
      ageConfirmed: r['age_confirmed_at'] != null,
      hideMap: r['hide_map'] as bool,
      hideSummits: r['hide_summits'] as bool,
    );
  }

  @override
  Future<void> confirmAge() async => await _client.rpc<void>('confirm_age').timeout(_timeout);

  @override
  Future<void> setHides({required bool hideMap, required bool hideSummits}) async => await _client
      .from('profiles')
      .update({'hide_map': hideMap, 'hide_summits': hideSummits})
      .eq('id', _uid)
      .select('id')
      .single() // no row touched is an error
      .timeout(_timeout);

  @override
  Future<void> setUsername(String name) async {
    try {
      // single(): an update that touches no row is an error, not a silent success.
      await _client.from('profiles').update({'username': name}).eq('id', _uid).select('id').single().timeout(_timeout);
    } on PostgrestException catch (e) {
      final error = switch ((e.code, e.message)) {
        ('23505', _) => UsernameError.taken,
        ('23514', _) => UsernameError.invalid,
        ('P0001', 'username_blocked') => UsernameError.blocked,
        ('P0001', 'age_not_confirmed') => UsernameError.ageNotConfirmed,
        _ => null,
      };
      if (error == null) rethrow;
      throw UsernameException(error);
    }
  }
}
