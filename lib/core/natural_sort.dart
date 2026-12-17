/// Compares [a] and [b] the way people read file names: runs of digits
/// compare by value, so `Episode 2` comes before `Episode 10`. Letters
/// compare without case; a tie falls back to the plain comparison so the
/// order is stable.
int compareNatural(String a, String b) {
  final x = _chunks.allMatches(a.toLowerCase()).map((m) => m[0]!).toList();
  final y = _chunks.allMatches(b.toLowerCase()).map((m) => m[0]!).toList();
  for (var i = 0; i < x.length && i < y.length; i++) {
    final result = _compareChunk(x[i], y[i]);
    if (result != 0) return result;
  }
  final byLength = x.length.compareTo(y.length);
  return byLength != 0 ? byLength : a.compareTo(b);
}

final _chunks = RegExp(r'\d+|\D+');
final _digits = RegExp(r'^\d');

int _compareChunk(String a, String b) {
  final aDigits = _digits.hasMatch(a);
  final bDigits = _digits.hasMatch(b);
  if (aDigits && bDigits) {
    // Compare by value without parsing, so long runs can't overflow:
    // strip leading zeros, then the longer run is the bigger number.
    final x = a.replaceFirst(RegExp('^0+(?=.)'), '');
    final y = b.replaceFirst(RegExp('^0+(?=.)'), '');
    final byLength = x.length.compareTo(y.length);
    if (byLength != 0) return byLength;
    final byValue = x.compareTo(y);
    return byValue != 0 ? byValue : a.length.compareTo(b.length);
  }
  return a.compareTo(b);
}
