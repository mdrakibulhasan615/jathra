// T-046 real friends: rpcs only. The server checks every rule.
import 'package:supabase_flutter/supabase_flutter.dart';

import '../data/data.dart';
import 'friends_remote.dart';

class SupabaseFriendsRemote implements FriendsRemote {
  SupabaseFriendsRemote(this._client);
  final SupabaseClient _client;

  static const _timeout = Duration(seconds: 30);

  Future<T> _rpc<T>(String name, [Map<String, Object>? params]) async {
    try {
      return await _client.rpc<T>(name, params: params).timeout(_timeout);
    } on PostgrestException catch (e) {
      final error = switch ((e.code, e.message)) {
        ('P0001', 'user_not_found' || 'request_not_found' || 'profile_not_found' || 'photo_not_found') => FriendRequestError.notFound,
        ('P0001', 'cannot_add_self' || 'cannot_block_self') => FriendRequestError.self,
        ('P0001', 'account_suspended') => FriendRequestError.suspended,
        ('P0001', 'report_limit_daily') => FriendRequestError.reportLimit,
        ('P0001', 'request_limit_daily') => FriendRequestError.limit,
        ('P0001', 'age_not_confirmed') => FriendRequestError.ageNotConfirmed,
        ('P0001', 'username_required') => FriendRequestError.noUsername,
        _ => null,
      };
      if (error == null) rethrow;
      throw FriendRequestException(error);
    }
  }

  @override
  Future<List<FriendEntry>> list() async => [
        for (final r in await _rpc<List<dynamic>>('list_friends'))
          FriendEntry(
            (r as Map)['user_id'] as String,
            r['username'] as String,
            FriendState.values.byName(r['state'] as String),
          ),
      ];

  @override
  Future<FriendState> send(String username) async =>
      FriendState.values.byName(await _rpc<String>('send_friend_request', {'target_username': username}));

  @override
  Future<void> accept(String id) => _rpc<void>('accept_friend_request', {'requester': id});

  @override
  Future<void> remove(String id) => _rpc<void>('remove_friend', {'other': id});

  @override
  Future<FriendProfile> profile(String id) async {
    final r = await _rpc<dynamic>('friend_profile', {'owner': id}) as Map;
    final countries = r['countries'] as List?;
    final statuses = PlaceStatus.values.asNameMap();
    return FriendProfile(
      username: r['username'] as String?,
      // A status from a newer app is skipped.
      countries: countries == null
          ? null
          : {
              for (final c in countries)
                if (statuses[(c as Map)['status']] != null) c['country_id'] as String: statuses[c['status']]!,
            },
      summits: (r['summits'] as List?)?.cast<String>(),
      wishlist: (r['wishlist'] as List?)?.cast<String>(),
    );
  }

  @override
  Future<List<LeaderEntry>> leaderboard() async => [
        for (final r in await _rpc<List<dynamic>>('leaderboard'))
          LeaderEntry(
            (r as Map)['user_id'] as String,
            r['username'] as String,
            countries: r['countries'] as int?,
            summits: r['summits'] as int?,
          ),
      ];

  @override
  Future<void> block(String id) => _rpc<void>('block_user', {'other': id});

  @override
  Future<void> unblock(String id) => _rpc<void>('unblock_user', {'other': id});

  @override
  Future<List<BlockedUser>> blocked() async => [
        for (final r in await _rpc<List<dynamic>>('list_blocked'))
          BlockedUser((r as Map)['user_id'] as String, r['username'] as String?),
      ];

  @override
  Future<void> report(String id, ReportReason reason, {String? note}) =>
      _rpc<void>('report_user', {'target': id, 'reason': reason.name, 'note': ?note});

  @override
  Future<void> reportPhoto(String photoId, ReportReason reason, {String? note}) =>
      _rpc<void>('report_photo', {'photo': photoId, 'reason': reason.name, 'note': ?note});

  @override
  Future<Map<String, Object?>> exportSocial() async =>
      Map<String, Object?>.from(await _rpc<dynamic>('export_social') as Map);
}
