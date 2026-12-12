// T-046 friend requests. Real implementation: supabase_friends_remote.dart.
import '../data/data.dart';

/// [incoming] and [outgoing] are pending requests.
enum FriendState { friend, incoming, outgoing }

class FriendEntry {
  const FriendEntry(this.userId, this.username, this.state);
  final String userId, username;
  final FriendState state;
}

/// A user the caller blocked. [username] is null when that user has none.
class BlockedUser {
  const BlockedUser(this.userId, this.username);
  final String userId;
  final String? username;
}

/// What a friend lets the caller see. A null list is hidden; an empty list has no entries.
class FriendProfile {
  const FriendProfile({this.username, this.countries, this.summits, this.wishlist});
  final String? username;

  /// Country id -> status.
  final Map<String, PlaceStatus>? countries;

  /// Peak ids.
  final List<String>? summits, wishlist;
}

/// One leaderboard row. A null count is hidden from the caller.
class LeaderEntry {
  const LeaderEntry(this.userId, this.username, {this.countries, this.summits});
  final String userId, username;
  final int? countries, summits;
}

enum ReportReason { spam, harassment, inappropriate, other }

enum FriendRequestError { notFound, self, limit, ageNotConfirmed, noUsername, suspended, reportLimit }

class FriendRequestException implements Exception {
  const FriendRequestException(this.error);
  final FriendRequestError error;
}

/// All calls act on the signed-in user. Network errors reach the caller as they are.
abstract interface class FriendsRemote {
  /// Friends and pending requests.
  Future<List<FriendEntry>> list();

  /// Exact username. Gives [FriendState.friend] when the other user asked first.
  /// Throws [FriendRequestException] when the server refuses.
  Future<FriendState> send(String username);

  /// Throws [FriendRequestException] (notFound) when the request is gone.
  Future<void> accept(String id);

  /// Declines, cancels or removes. No row is not an error.
  Future<void> remove(String id);

  /// Throws [FriendRequestException] (notFound) when the caller cannot see the profile.
  Future<FriendProfile> profile(String id);

  /// The caller and the friends, unsorted. Empty when the caller is suspended.
  Future<List<LeaderEntry>> leaderboard();

  /// Cuts access both ways and drops the friendship.
  Future<void> block(String id);

  /// Removes the caller's block only. The friendship does not come back.
  Future<void> unblock(String id);

  Future<List<BlockedUser>> blocked();

  /// Stores the report and blocks the user.
  Future<void> report(String id, ReportReason reason, {String? note});

  /// Stores the report. No block. Throws [FriendRequestException] (notFound) when the photo is not visible.
  Future<void> reportPhoto(String photoId, ReportReason reason, {String? note});

  /// The caller's social data for the export file.
  Future<Map<String, Object?>> exportSocial();
}
