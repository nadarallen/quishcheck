import 'dart:math';

/// Optimal String Alignment (restricted Damerau-Levenshtein) distance with
/// early exit when the distance exceeds [maxDistance].
///
/// Returns [maxDistance] + 1 whenever the true distance is strictly greater
/// than [maxDistance].
int damerauOsaDistance(String a, String b, {int maxDistance = 2}) {
  final m = a.length;
  final n = b.length;
  if ((m - n).abs() > maxDistance) return maxDistance + 1;
  if (m == 0) return n <= maxDistance ? n : maxDistance + 1;
  if (n == 0) return m <= maxDistance ? m : maxDistance + 1;

  var prev2 = List<int>.filled(n + 1, 0);
  var prev = List<int>.generate(n + 1, (j) => j);
  var curr = List<int>.filled(n + 1, 0);
  var prevRowMin = 0;

  for (var i = 1; i <= m; i++) {
    curr[0] = i;
    var rowMin = i;
    final ai = a.codeUnitAt(i - 1);

    for (var j = 1; j <= n; j++) {
      final bj = b.codeUnitAt(j - 1);
      final cost = ai == bj ? 0 : 1;
      var val = min(min(prev[j] + 1, curr[j - 1] + 1), prev[j - 1] + cost);

      if (i > 1 &&
          j > 1 &&
          ai == b.codeUnitAt(j - 2) &&
          a.codeUnitAt(i - 2) == bj) {
        val = min(val, prev2[j - 2] + 1);
      }

      curr[j] = val;
      if (val < rowMin) rowMin = val;
    }

    if (i > 1 && rowMin > maxDistance && prevRowMin > maxDistance) {
      return maxDistance + 1;
    }

    prevRowMin = rowMin;
    final tmp = prev2;
    prev2 = prev;
    prev = curr;
    curr = tmp;
  }

  final dist = prev[n];
  return dist <= maxDistance ? dist : maxDistance + 1;
}
