// T-051 QR payload. A scan is untrusted input: exact prefix and username rule, or nothing.
const _prefix = 'jathra:u:';
final _username = RegExp(r'^[a-z0-9_]{3,30}$');

String friendQrPayload(String username) => '$_prefix$username';

/// The username in [raw], or null when [raw] is not a Jathra friend code.
String? parseFriendQr(String? raw) {
  if (raw == null || !raw.startsWith(_prefix)) return null;
  final name = raw.substring(_prefix.length);
  return _username.hasMatch(name) ? name : null;
}
