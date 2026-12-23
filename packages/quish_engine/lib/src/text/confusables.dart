import '../data/confusables_data.g.dart';
import '../idna/idna.dart';

abstract final class Confusables {
  static final Map<int, String> _map = _buildMap();

  static Map<int, String> _buildMap() {
    final map = <int, String>{};
    for (final line in confusablesData.split('\n')) {
      if (line.isEmpty) continue;
      final tab = line.indexOf('\t');
      if (tab <= 0) continue;
      final code = int.parse(line.substring(0, tab), radix: 16);
      final target = line.substring(tab + 1);
      map[code] = target;
    }
    return map;
  }

  /// Applies the Unicode confusable mapping to [input] and lowercases ASCII.
  ///
  /// Running a second pass after ASCII lowercasing ensures uppercase mappings
  /// such as Cyrillic `М` -> `M` -> `m` -> `rn` converge to the same skeleton
  /// as lowercase `m` -> `rn`.
  static String skeleton(String input) {
    final first = _mapOnce(input);
    final lowered = Idna.asciiLower(first);
    return Idna.asciiLower(_mapOnce(lowered));
  }

  static String _mapOnce(String input) {
    final out = StringBuffer();
    for (final rune in input.runes) {
      final mapped = _map[rune];
      if (mapped != null) {
        out.write(mapped);
      } else {
        out.writeCharCode(rune);
      }
    }
    return out.toString();
  }
}
