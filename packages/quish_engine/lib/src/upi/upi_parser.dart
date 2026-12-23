import '../idna/idna.dart';
import '../model/report.dart';

final class UpiParseResult {
  const UpiParseResult({required this.payment, required this.isMalformed});

  final UpiPayment payment;
  final bool isMalformed;
}

abstract final class UpiParser {
  static UpiParseResult parse(String input) {
    final trimmed = input.trim();
    final qIdx = trimmed.indexOf('?');
    if (qIdx == -1) {
      return const UpiParseResult(payment: UpiPayment(), isMalformed: true);
    }

    final prefix = Idna.asciiLower(
      trimmed.substring(0, qIdx).replaceAll(RegExp(r'[\t\n\r]'), ''),
    );
    if (prefix != 'upi://pay' && prefix != 'upi://pay/') {
      return const UpiParseResult(payment: UpiPayment(), isMalformed: true);
    }

    var query = trimmed.substring(qIdx + 1);
    final hashIdx = query.indexOf('#');
    var hidesParams = false;
    if (hashIdx != -1) {
      // An app that reads past `#` would see settings we do not show.
      final fragment = query.substring(hashIdx + 1);
      hidesParams = fragment.contains('&') || fragment.contains('=');
      query = query.substring(0, hashIdx);
    }
    if (query.isEmpty) {
      return const UpiParseResult(payment: UpiPayment(), isMalformed: true);
    }

    final values = <String, String>{};
    final seenKeys = <String>{};
    final duplicateKeys = <String>[];
    var isMalformed = hidesParams;

    for (final part in query.split('&')) {
      if (part.isEmpty) continue;
      final eqIdx = part.indexOf('=');
      if (eqIdx == -1) {
        isMalformed = true;
        continue;
      }

      final rawKey = _tryDecodeQueryComponent(part.substring(0, eqIdx));
      final rawVal = _tryDecodeQueryComponent(part.substring(eqIdx + 1));
      if (rawKey == null || rawVal == null) {
        isMalformed = true;
        continue;
      }

      final key = Idna.asciiLower(rawKey.trim());
      if (key.isEmpty) {
        isMalformed = true;
        continue;
      }

      if (!seenKeys.add(key)) {
        if (!duplicateKeys.contains(key)) {
          duplicateKeys.add(key);
        }
      } else {
        values[key] = rawVal;
      }
    }

    final pa = _nonEmptyOrNull(values['pa']);
    String? handle;
    if (pa != null) {
      final atIdx = pa.indexOf('@');
      if (atIdx > 0 && atIdx == pa.lastIndexOf('@') && atIdx + 1 < pa.length) {
        handle = Idna.asciiLower(pa.substring(atIdx + 1));
      }
    }

    final payment = UpiPayment(
      payeeVpa: pa,
      payeeName: _nonEmptyOrNull(values['pn']),
      amount: _nonEmptyOrNull(values['am']),
      currency: _nonEmptyOrNull(values['cu']),
      note: _nonEmptyOrNull(values['tn']),
      merchantCode: _nonEmptyOrNull(values['mc']),
      txnRef: _nonEmptyOrNull(values['tr']),
      mode: _nonEmptyOrNull(values['mode']),
      handle: handle,
      duplicateKeys: List<String>.unmodifiable(duplicateKeys),
    );

    return UpiParseResult(payment: payment, isMalformed: isMalformed);
  }

  static final _nonAsciiRe = RegExp(r'[^\x00-\x7F]+');

  static String? _tryDecodeQueryComponent(String s) {
    // decodeQueryComponent throws on raw non-ASCII, which is valid in names
    // and notes, so encode those runs first.
    final ascii = s.replaceAllMapped(
      _nonAsciiRe,
      (m) => Uri.encodeComponent(m[0]!),
    );
    try {
      return Uri.decodeQueryComponent(ascii);
    } on ArgumentError {
      return null;
    } on FormatException {
      return null;
    }
  }

  static String? _nonEmptyOrNull(String? raw) {
    if (raw == null) return null;
    final trimmed = raw.trim();
    return trimmed.isEmpty ? null : trimmed;
  }
}
