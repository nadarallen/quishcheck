import 'package:quish_engine/src/upi/upi_parser.dart';
import 'package:test/test.dart';

void main() {
  test('parses full pay uri', () {
    final result = UpiParser.parse(
      'upi://pay?pa=shop@okaxis&pn=Fresh+Mart&am=150.00&cu=INR&tn=Groceries&mc=5411&tr=TXN123&mode=02',
    );
    expect(result.isMalformed, isFalse);
    expect(result.payment.payeeVpa, 'shop@okaxis');
    expect(result.payment.payeeName, 'Fresh Mart');
    expect(result.payment.amount, '150.00');
    expect(result.payment.currency, 'INR');
    expect(result.payment.note, 'Groceries');
    expect(result.payment.merchantCode, '5411');
    expect(result.payment.txnRef, 'TXN123');
    expect(result.payment.mode, '02');
    expect(result.payment.handle, 'okaxis');
    expect(result.payment.duplicateKeys, isEmpty);
  });

  test('detects duplicate pa', () {
    final result = UpiParser.parse(
      'upi://pay?pa=first@okaxis&pn=Shop&pa=second@ybl&am=10&am=20',
    );
    expect(result.isMalformed, isFalse);
    expect(result.payment.payeeVpa, 'first@okaxis');
    expect(result.payment.duplicateKeys, ['pa', 'am']);
  });

  test('uppercase keys', () {
    final result = UpiParser.parse(
      'UPI://PAY?PA=merchant@OKAXIS&PN=Corner+Store&AM=25&CU=INR&TN=Tea',
    );
    expect(result.isMalformed, isFalse);
    expect(result.payment.payeeVpa, 'merchant@OKAXIS');
    expect(result.payment.handle, 'okaxis');
    expect(result.payment.payeeName, 'Corner Store');
    expect(result.payment.amount, '25');
    expect(result.payment.currency, 'INR');
    expect(result.payment.note, 'Tea');
  });

  test('plus sign and %20 in pn', () {
    final result = UpiParser.parse(
      'upi://pay?pa=shop@okaxis&pn=Acme+Tea%20House&tn=Cup%20of+chai',
    );
    expect(result.isMalformed, isFalse);
    expect(result.payment.payeeName, 'Acme Tea House');
    expect(result.payment.note, 'Cup of chai');
  });

  test('bad percent-encoding is malformed', () {
    final badVal = UpiParser.parse('upi://pay?pa=shop@okaxis&pn=Bad%ZZName');
    expect(badVal.isMalformed, isTrue);

    final badKey = UpiParser.parse('upi://pay?%2=shop@okaxis');
    expect(badKey.isMalformed, isTrue);

    final noEquals = UpiParser.parse('upi://pay?garbage');
    expect(noEquals.isMalformed, isTrue);
  });

  test('missing query', () {
    final noQuestion = UpiParser.parse('upi://pay');
    expect(noQuestion.isMalformed, isTrue);
    expect(noQuestion.payment.payeeVpa, isNull);

    final emptyQuery = UpiParser.parse('upi://pay?');
    expect(emptyQuery.isMalformed, isTrue);
    expect(emptyQuery.payment.payeeVpa, isNull);
  });

  test('raw non-ASCII values are kept and valid', () {
    for (final value in ['Café', 'शर्मा स्टोर', 'Refund ₹500']) {
      final result = UpiParser.parse(
        'upi://pay?pa=shop@okaxis&pn=$value&tn=$value',
      );
      expect(result.isMalformed, isFalse, reason: value);
      expect(result.payment.payeeName, value);
      expect(result.payment.note, value);
    }
  });

  test('invalid percent-encoding next to raw non-ASCII is malformed', () {
    for (final value in ['Café%ZZ', 'Café%FF']) {
      final result = UpiParser.parse('upi://pay?pa=shop@okaxis&pn=$value');
      expect(result.isMalformed, isTrue, reason: value);
    }
  });

  test('lone surrogate does not throw', () {
    expect(
      () => UpiParser.parse('upi://pay?pa=shop@okaxis&pn=a\uD800'),
      returnsNormally,
    );
  });

  test('plain fragment is stripped', () {
    final result = UpiParser.parse('upi://pay?pa=shop@okaxis#ref');
    expect(result.isMalformed, isFalse);
    expect(result.payment.payeeVpa, 'shop@okaxis');
  });

  test('parameters after # are flagged, not silently dropped', () {
    for (final tail in ['tn=Order#12&am=5000', 'tn=x#x&am=500', 'x=1#am=5']) {
      final result = UpiParser.parse('upi://pay?pa=shop@okaxis&$tail');
      expect(result.isMalformed, isTrue, reason: tail);
    }
  });
}
