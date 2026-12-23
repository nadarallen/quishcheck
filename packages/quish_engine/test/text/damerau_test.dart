import 'package:quish_engine/src/text/damerau.dart';
import 'package:test/test.dart';

void main() {
  test('damerau OSA basic edits and transposition', () {
    expect(damerauOsaDistance('paytm', 'paytm'), 0);
    expect(damerauOsaDistance('paytm', 'paymt'), 1);
    expect(damerauOsaDistance('paytm', 'paytrn'), 2);
    expect(damerauOsaDistance('kotak', 'kodak'), 1);
    expect(damerauOsaDistance('sbi', 'fbi'), 1);
    // Optimal String Alignment does not edit a substring twice (ca -> abc is 3).
    expect(damerauOsaDistance('ca', 'abc', maxDistance: 3), 3);
    expect(damerauOsaDistance('ca', 'abc', maxDistance: 2), 3);
  });

  test('damerau OSA early exit above maxDistance', () {
    expect(damerauOsaDistance('paytm', 'amazon', maxDistance: 2), 3);
    expect(damerauOsaDistance('sbi', 'icicibank', maxDistance: 2), 3);
    expect(damerauOsaDistance('', 'abcd', maxDistance: 2), 3);
    expect(damerauOsaDistance('abcd', '', maxDistance: 2), 3);
    expect(damerauOsaDistance('', 'ab', maxDistance: 2), 2);
  });
}
