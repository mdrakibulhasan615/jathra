// T-045 fake ProfileRemote, T-046 fake FriendsRemote. No main: shared test helper.
// T-046 contract (lib/social/friends_remote.dart):
//   enum FriendState { friend, incoming, outgoing }
//   FriendEntry(userId, username, state)            positional
//   enum FriendRequestError { notFound, self, limit, ageNotConfirmed, noUsername }
//   FriendRequestException(error)                   positional
//   abstract interface class FriendsRemote { list(); send(username) -> FriendState; accept(id); remove(id) }
//   T-047: block(id); unblock(id); blocked() -> BlockedUser(userId, username?); report(id, reason, {note});
//   exportSocial(); FriendRequestError.suspended, reportLimit.
//   T-048: profile(id) -> FriendProfile; FriendRequestError.notFound when the caller cannot see it.
//     ProfileRemote.setHides({hideMap, hideSummits}); SocialProfile.hideMap/hideSummits.
//   T-052: leaderboard() -> LeaderEntry(userId, username, {countries, summits}); null = hidden.
//   AppServices: friendsRemote (set together with profileRemote), ValueNotifier<int> friendRequests.
import 'dart:async';

import 'package:summit_tracker/social/friends_remote.dart';
import 'package:summit_tracker/social/profile_remote.dart';

import '../sync/sync_fakes.dart';

/// Profiles per uid of [auth]. Behaves like the server: regex, taken and blocked names.
class FakeProfileRemote implements ProfileRemote {
  FakeProfileRemote(this.auth);
  final FakeAuth auth;
  final profiles = <String, SocialProfile>{};
  final calls = <String>[];
  Object? failLoad, failConfirm, failSet, failHides;
  final taken = <String>{}, blocked = <String>{};

  /// A call waits while its gate is set. Load gates are per uid.
  final loadGates = <String, Completer<void>>{};
  Completer<void>? confirmGate, setGate, hidesGate;

  static SocialProfile profile({String? name, bool age = false, bool hideMap = false, bool hideSummits = false}) =>
      SocialProfile(username: name, ageConfirmed: age, hideMap: hideMap, hideSummits: hideSummits);

  @override
  Future<SocialProfile> load() async {
    final uid = auth.currentUserId!;
    calls.add('load $uid');
    await loadGates[uid]?.future;
    if (failLoad != null) throw failLoad!;
    return profiles[uid] ?? profile();
  }

  @override
  Future<void> confirmAge() async {
    final uid = auth.currentUserId!;
    calls.add('confirmAge $uid');
    await confirmGate?.future;
    if (failConfirm != null) throw failConfirm!;
    profiles[uid] = profile(name: profiles[uid]?.username, age: true);
  }

  @override
  Future<void> setUsername(String name) async {
    final uid = auth.currentUserId!;
    calls.add('setUsername $uid $name');
    await setGate?.future;
    if (failSet != null) throw failSet!;
    if (!RegExp(r'^[a-z0-9_]{3,30}$').hasMatch(name)) throw UsernameException(UsernameError.invalid);
    if (taken.contains(name)) throw UsernameException(UsernameError.taken);
    if (blocked.contains(name)) throw UsernameException(UsernameError.blocked);
    profiles[uid] = profile(
      name: name,
      age: true,
      hideMap: profiles[uid]?.hideMap ?? false,
      hideSummits: profiles[uid]?.hideSummits ?? false,
    );
  }

  @override
  Future<void> setHides({required bool hideMap, required bool hideSummits}) async {
    final uid = auth.currentUserId!;
    calls.add('setHides $uid $hideMap $hideSummits');
    await hidesGate?.future;
    if (failHides != null) throw failHides!;
    final p = profiles[uid];
    profiles[uid] = profile(name: p?.username, age: p?.ageConfirmed ?? false, hideMap: hideMap, hideSummits: hideSummits);
  }
}

/// Friend lists per uid of [auth]. Behaves like the server for one user's view.
class FakeFriendsRemote implements FriendsRemote {
  FakeFriendsRemote(this.auth);
  final FakeAuth auth;
  final lists = <String, List<FriendEntry>>{};
  final calls = <String>[];
  Object? failList, failSend, failAccept, failRemove, failBlock, failUnblock, failReport, failBlocked;
  final blocks = <String, List<BlockedUser>>{};
  Map<String, Object?> social = {'username': 'alice'};

  /// Names that [send] finds. The user id of name n is 'id-n'.
  final known = <String>{};
  String? ownName;

  /// A call waits while its gate is set. List gates are per uid.
  final listGates = <String, Completer<void>>{};
  Completer<void>? actionGate;

  static FriendEntry entry(String name, FriendState state) => FriendEntry('id-$name', name, state);

  List<FriendEntry> _of(String uid) => lists[uid] ??= [];

  int count(String prefix) => calls.where((c) => c.startsWith(prefix)).length;

  @override
  Future<List<FriendEntry>> list() async {
    final uid = auth.currentUserId!;
    calls.add('list $uid');
    await listGates[uid]?.future;
    if (failList != null) throw failList!;
    return List.of(_of(uid));
  }

  @override
  Future<FriendState> send(String username) async {
    final uid = auth.currentUserId!;
    calls.add('send $uid $username');
    await actionGate?.future;
    if (failSend != null) throw failSend!;
    if (username == ownName) throw FriendRequestException(FriendRequestError.self);
    final l = _of(uid);
    final i = l.indexWhere((e) => e.username == username);
    if (i < 0 && !known.contains(username)) throw FriendRequestException(FriendRequestError.notFound);
    if (i < 0) {
      l.add(entry(username, FriendState.outgoing));
      return FriendState.outgoing;
    }
    if (l[i].state == FriendState.incoming) l[i] = entry(username, FriendState.friend);
    return l[i].state;
  }

  @override
  Future<void> accept(String id) async {
    final uid = auth.currentUserId!;
    calls.add('accept $uid $id');
    await actionGate?.future;
    if (failAccept != null) throw failAccept!;
    final l = _of(uid);
    final i = l.indexWhere((e) => e.userId == id && e.state == FriendState.incoming);
    if (i < 0) throw FriendRequestException(FriendRequestError.notFound);
    l[i] = entry(l[i].username, FriendState.friend);
  }

  @override
  Future<void> remove(String id) async {
    final uid = auth.currentUserId!;
    calls.add('remove $uid $id');
    await actionGate?.future;
    if (failRemove != null) throw failRemove!;
    _of(uid).removeWhere((e) => e.userId == id);
  }

  List<BlockedUser> _blocksOf(String uid) => blocks[uid] ??= [];

  void _block(String uid, String id) {
    final name = _of(uid).where((e) => e.userId == id).firstOrNull?.username;
    _of(uid).removeWhere((e) => e.userId == id);
    if (!_blocksOf(uid).any((b) => b.userId == id)) _blocksOf(uid).add(BlockedUser(id, name));
  }

  @override
  Future<void> block(String id) async {
    final uid = auth.currentUserId!;
    calls.add('block $uid $id');
    await actionGate?.future;
    if (failBlock != null) throw failBlock!;
    _block(uid, id);
  }

  @override
  Future<void> unblock(String id) async {
    final uid = auth.currentUserId!;
    calls.add('unblock $uid $id');
    await actionGate?.future;
    if (failUnblock != null) throw failUnblock!;
    _blocksOf(uid).removeWhere((b) => b.userId == id);
  }

  @override
  Future<List<BlockedUser>> blocked() async {
    final uid = auth.currentUserId!;
    // Not in [calls]: it is part of each list load, and 'blocked' would match count('block').
    if (failBlocked != null) throw failBlocked!;
    return List.of(_blocksOf(uid));
  }

  @override
  Future<void> report(String id, ReportReason reason, {String? note}) async {
    final uid = auth.currentUserId!;
    calls.add('report $uid $id ${reason.name} ${note ?? '-'}');
    await actionGate?.future;
    if (failReport != null) throw failReport!;
    _block(uid, id);
  }

  /// Visible friend profiles by user id. A missing id is notFound, like the server.
  final friendProfiles = <String, FriendProfile>{};
  Object? failProfile;
  Completer<void>? profileGate;

  @override
  Future<FriendProfile> profile(String id) async {
    calls.add('profile ${auth.currentUserId} $id');
    await profileGate?.future;
    if (failProfile != null) throw failProfile!;
    return friendProfiles[id] ?? (throw FriendRequestException(FriendRequestError.notFound));
  }

  /// Leaderboard rows per caller uid, in server order (the UI sorts).
  final leaderboards = <String, List<LeaderEntry>>{};
  final leaderboardGates = <String, Completer<void>>{};
  Object? failLeaderboard;

  @override
  Future<List<LeaderEntry>> leaderboard() async {
    final uid = auth.currentUserId!;
    calls.add('leaderboard $uid');
    await leaderboardGates[uid]?.future;
    if (failLeaderboard != null) throw failLeaderboard!;
    return List.of(leaderboards[uid] ?? const []);
  }

  Object? failReportPhoto;

  @override
  Future<void> reportPhoto(String photoId, ReportReason reason, {String? note}) async {
    calls.add('reportPhoto ${auth.currentUserId} $photoId ${reason.name} ${note ?? '-'}');
    await actionGate?.future;
    if (failReportPhoto != null) throw failReportPhoto!;
  }

  @override
  Future<Map<String, Object?>> exportSocial() async {
    calls.add('exportSocial ${auth.currentUserId}');
    return social;
  }
}
