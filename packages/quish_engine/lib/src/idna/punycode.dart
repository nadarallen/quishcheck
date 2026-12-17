final class PunycodeException implements Exception {
  const PunycodeException(this.message);

  final String message;

  @override
  String toString() => 'PunycodeException: $message';
}

abstract final class Punycode {
  static const int _base = 36;
  static const int _tmin = 1;
  static const int _tmax = 26;
  static const int _skew = 38;
  static const int _damp = 700;
  static const int _initialBias = 72;
  static const int _initialN = 0x80;
  static const int _delimiter = 0x2D; // '-'
  static const int _maxInt = 0x7FFFFFFF;

  static String encode(String input) {
    final runes = input.runes.toList(growable: false);
    final out = StringBuffer();

    var basicCount = 0;
    for (final r in runes) {
      if (r < _initialN) {
        out.writeCharCode(r);
        basicCount++;
      }
    }

    var h = basicCount;
    final b = basicCount;
    if (b > 0) {
      out.writeCharCode(_delimiter);
    }

    var n = _initialN;
    var delta = 0;
    var bias = _initialBias;

    while (h < runes.length) {
      var m = _maxInt;
      for (final r in runes) {
        if (r >= n && r < m) {
          m = r;
        }
      }

      final step = m - n;
      if (step > (_maxInt - delta) ~/ (h + 1)) {
        throw const PunycodeException('Overflow during encode');
      }
      delta += step * (h + 1);
      n = m;

      for (final c in runes) {
        if (c < n) {
          delta++;
          if (delta > _maxInt) {
            throw const PunycodeException('Overflow during encode');
          }
        } else if (c == n) {
          var q = delta;
          for (var k = _base; ; k += _base) {
            final t = _threshold(k, bias);
            if (q < t) break;
            final digit = t + (q - t) % (_base - t);
            out.writeCharCode(_encodeDigit(digit));
            q = (q - t) ~/ (_base - t);
          }
          out.writeCharCode(_encodeDigit(q));
          bias = _adapt(delta, h + 1, h == b);
          delta = 0;
          h++;
        }
      }
      delta++;
      n++;
    }

    return out.toString();
  }

  static String decode(String input) {
    final units = input.codeUnits;
    final lastDelim = input.lastIndexOf('-');
    final output = <int>[];

    var index = 0;
    if (lastDelim >= 0) {
      for (var j = 0; j < lastDelim; j++) {
        final c = units[j];
        if (c >= _initialN) {
          throw const PunycodeException(
            'Non-basic code point before delimiter',
          );
        }
        output.add(c);
      }
      index = lastDelim + 1;
    }

    var n = _initialN;
    var i = 0;
    var bias = _initialBias;

    while (index < units.length) {
      final oldI = i;
      var w = 1;
      for (var k = _base; ; k += _base) {
        if (index >= units.length) {
          throw const PunycodeException('Unexpected end of punycode input');
        }
        final digit = _decodeDigit(units[index++]);
        if (digit < 0) {
          throw const PunycodeException('Invalid punycode digit');
        }
        if (digit > (_maxInt - i) ~/ w) {
          throw const PunycodeException('Overflow during decode');
        }
        i += digit * w;
        final t = _threshold(k, bias);
        if (digit < t) break;
        if (w > _maxInt ~/ (_base - t)) {
          throw const PunycodeException('Overflow during decode weight');
        }
        w *= _base - t;
      }

      final outLenPlusOne = output.length + 1;
      bias = _adapt(i - oldI, outLenPlusOne, oldI == 0);
      final nIncrement = i ~/ outLenPlusOne;
      if (nIncrement > _maxInt - n) {
        throw const PunycodeException('Overflow in code point');
      }
      n += nIncrement;
      if (n > 0x10FFFF || (n >= 0xD800 && n <= 0xDFFF)) {
        throw const PunycodeException('Invalid Unicode scalar value');
      }
      i %= outLenPlusOne;
      output.insert(i, n);
      i++;
    }

    return String.fromCharCodes(output);
  }

  static int _threshold(int k, int bias) {
    if (k <= bias + _tmin) return _tmin;
    if (k >= bias + _tmax) return _tmax;
    return k - bias;
  }

  static int _adapt(int delta, int numPoints, bool firstTime) {
    var d = firstTime ? delta ~/ _damp : delta >> 1;
    d += d ~/ numPoints;
    var k = 0;
    while (d > ((_base - _tmin) * _tmax) ~/ 2) {
      d ~/= _base - _tmin;
      k += _base;
    }
    return k + (((_base - _tmin + 1) * d) ~/ (d + _skew));
  }

  static int _decodeDigit(int cp) {
    if (cp >= 0x30 && cp <= 0x39) return cp - 0x30 + 26; // 0-9 -> 26..35
    if (cp >= 0x41 && cp <= 0x5A) return cp - 0x41; // A-Z -> 0..25
    if (cp >= 0x61 && cp <= 0x7A) return cp - 0x61; // a-z -> 0..25
    return -1;
  }

  static int _encodeDigit(int d) {
    if (d < 26) return d + 0x61; // a-z
    return d - 26 + 0x30; // 0-9
  }
}
