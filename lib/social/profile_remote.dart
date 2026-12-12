// T-045 own social profile. Real implementation: supabase_profile_remote.dart.

/// The signed-in user's own profile.
class SocialProfile {
  const SocialProfile({this.username, required this.ageConfirmed, this.hideMap = false, this.hideSummits = false});
  final String? username;

  /// What friends do not see. [hideSummits] also hides the peak wishlist.
  final bool hideMap, hideSummits;

  /// The server holds the 13+ confirmation (needed before any friend feature).
  final bool ageConfirmed;
}

enum UsernameError { taken, blocked, invalid, ageNotConfirmed }

class UsernameException implements Exception {
  const UsernameException(this.error);
  final UsernameError error;
}

/// All calls act on the signed-in user. Network errors reach the caller as they are.
abstract interface class ProfileRemote {
  Future<SocialProfile> load();
  Future<void> confirmAge();

  /// Throws [UsernameException] when the server refuses the name.
  Future<void> setUsername(String name);

  Future<void> setHides({required bool hideMap, required bool hideSummits});
}
