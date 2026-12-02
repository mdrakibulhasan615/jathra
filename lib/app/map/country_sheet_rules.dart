const int minYear = 1900;
const int maxVisits = 100000;
const int maxNotes = 20000;
const int notesCounterAt = 18000;

/// Error text for the year field, or null when it is valid or empty (empty = unchanged).
String? yearError(String text, int currentYear) {
  final t = text.trim();
  if (t.isEmpty) return null;
  final max = currentYear + 1;
  final y = RegExp(r'^\d{4}$').hasMatch(t) ? int.parse(t) : null;
  final bad = y == null || y < minYear || y > max;
  return bad ? 'Enter a year from $minYear to $max.' : null;
}
