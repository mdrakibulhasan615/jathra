// T-046 real remote against a local fake PostgREST: rpc names, params, error mapping.
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:summit_tracker/data/data.dart';
import 'package:summit_tracker/social/friends_remote.dart';
import 'package:summit_tracker/social/supabase_friends_remote.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

void main() {
  late HttpServer server;
  late SupabaseClient client;
  late SupabaseFriendsRemote remote;
  final calls = <(String, Object?)>[];
  var status = 200;
  Object? reply;

  setUp(() async {
    calls.clear();
    status = 200;
    server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    server.listen((r) async {
      final body = await utf8.decodeStream(r);
      calls.add((r.uri.path, body.isEmpty ? null : jsonDecode(body)));
      r.response
        ..statusCode = status
        ..headers.contentType = ContentType.json
        ..write(jsonEncode(reply));
      await r.response.close();
    });
    client = SupabaseClient('http://127.0.0.1:${server.port}', 'key',
        authOptions: const AuthClientOptions(autoRefreshToken: false));
    remote = SupabaseFriendsRemote(client);
  });
  tearDown(() async {
    await client.dispose();
    await server.close(force: true);
  });

  test('calls by rpc and argument name', () async {
    reply = [
      {'user_id': 'u1', 'username': 'carol', 'state': 'incoming'},
    ];
    final e = (await remote.list()).single;
    expect((e.userId, e.username, e.state), ('u1', 'carol', FriendState.incoming));
    reply = 'outgoing';
    expect(await remote.send('carol'), FriendState.outgoing);
    reply = null;
    await remote.accept('u1');
    await remote.remove('u1');
    expect([for (final c in calls) c.$1.split('/').last],
        ['list_friends', 'send_friend_request', 'accept_friend_request', 'remove_friend']);
    expect(calls[1].$2, {'target_username': 'carol'});
    expect(calls[2].$2, {'requester': 'u1'});
    expect(calls[3].$2, {'other': 'u1'});
  });

  test('T-047: rpc and argument names for block, report, export', () async {
    reply = null;
    await remote.block('u1');
    await remote.unblock('u1');
    await remote.report('u1', ReportReason.harassment);
    await remote.report('u1', ReportReason.spam, note: 'n');
    reply = [
      {'user_id': 'u1', 'username': null},
    ];
    final b = (await remote.blocked()).single;
    expect((b.userId, b.username), ('u1', null));
    reply = {'username': 'alice'};
    expect(await remote.exportSocial(), {'username': 'alice'});
    expect([for (final c in calls) c.$1.split('/').last],
        ['block_user', 'unblock_user', 'report_user', 'report_user', 'list_blocked', 'export_social']);
    expect(calls[0].$2, {'other': 'u1'});
    expect(calls[1].$2, {'other': 'u1'});
    expect(calls[2].$2, {'target': 'u1', 'reason': 'harassment'});
    expect(calls[3].$2, {'target': 'u1', 'reason': 'spam', 'note': 'n'});
  });

  test('T-048: friend_profile params and parsing; hidden is null, none is empty', () async {
    reply = {
      'username': 'carol',
      'countries': [
        {'country_id': 'MYS', 'status': 'been'},
        {'country_id': 'SGP', 'status': 'lived'},
        {'country_id': 'FRA', 'status': 'wishlist'},
        {'country_id': 'JPN', 'status': 'from_a_newer_app'},
      ],
      'summits': ['peak:Q1'],
      'wishlist': <String>[],
    };
    final p = await remote.profile('u1');
    expect(calls.single.$1.split('/').last, 'friend_profile');
    expect(calls.single.$2, {'owner': 'u1'});
    expect(p.username, 'carol');
    expect(p.countries, {'MYS': PlaceStatus.been, 'SGP': PlaceStatus.lived, 'FRA': PlaceStatus.wishlist});
    expect(p.summits, ['peak:Q1']);
    expect(p.wishlist, isEmpty);
    reply = {'username': null, 'countries': null, 'summits': null, 'wishlist': null};
    final hidden = await remote.profile('u1');
    expect((hidden.username, hidden.countries, hidden.summits, hidden.wishlist), (null, null, null, null));
  });

  test('T-048: profile_not_found maps to notFound', () async {
    status = 400;
    reply = {'code': 'P0001', 'message': 'profile_not_found'};
    await expectLater(remote.profile('u1'),
        throwsA(isA<FriendRequestException>().having((e) => e.error, 'error', FriendRequestError.notFound)));
  });

  test('P0001 messages map to FriendRequestError', () async {
    status = 400;
    for (final (message, error) in [
      ('user_not_found', FriendRequestError.notFound),
      ('request_not_found', FriendRequestError.notFound),
      ('cannot_add_self', FriendRequestError.self),
      ('request_limit_daily', FriendRequestError.limit),
      ('age_not_confirmed', FriendRequestError.ageNotConfirmed),
      ('username_required', FriendRequestError.noUsername),
      ('cannot_block_self', FriendRequestError.self),
      ('account_suspended', FriendRequestError.suspended),
      ('report_limit_daily', FriendRequestError.reportLimit),
    ]) {
      reply = {'code': 'P0001', 'message': message};
      await expectLater(remote.send('x'),
          throwsA(isA<FriendRequestException>().having((e) => e.error, message, error)));
    }
    reply = {'code': '42501', 'message': 'permission denied'};
    await expectLater(remote.send('x'), throwsA(isA<PostgrestException>()));
  });
}
