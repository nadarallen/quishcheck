import 'package:quish_engine/quish_engine.dart';
import 'package:test/test.dart';

void main() {
  const engine = QuishEngine();

  List<String> ruleIds(String input) =>
      engine.analyze(input).findings.map((f) => f.ruleId).toList();

  group('UPI-MALFORMED', () {
    test('fires on missing pa, invalid VPA, or broken percent-encoding', () {
      expect(ruleIds('upi://pay?pn=Shop&am=10'), contains('UPI-MALFORMED'));
      expect(ruleIds('upi://pay?pa=badvpa'), contains('UPI-MALFORMED'));
      expect(
        ruleIds('upi://pay?pa=shop@okaxis&pn=Bad%ZZ'),
        contains('UPI-MALFORMED'),
      );
    });

    test('does not fire on valid upi pay URI', () {
      expect(
        ruleIds('upi://pay?pa=shop@okaxis&pn=Fresh+Mart&cu=INR'),
        isNot(contains('UPI-MALFORMED')),
      );
    });
  });

  group('UPI-DUPLICATE-PARAM', () {
    test('fires when any key is repeated', () {
      expect(
        ruleIds('upi://pay?pa=a@okaxis&pa=b@ybl'),
        contains('UPI-DUPLICATE-PARAM'),
      );
      expect(
        ruleIds('upi://pay?pa=a@okaxis&tr=1&TR=2'),
        contains('UPI-DUPLICATE-PARAM'),
      );
    });

    test('does not fire when keys are unique', () {
      expect(
        ruleIds('upi://pay?pa=shop@okaxis&pn=Shop&am=100'),
        isNot(contains('UPI-DUPLICATE-PARAM')),
      );
    });
  });

  group('UPI-AMOUNT-PREFILLED', () {
    test('fires when am is present and explains receive-money trap', () {
      final report = engine.analyze('upi://pay?pa=shop@okaxis&am=499');
      final finding = report.findings.firstWhere(
        (f) => f.ruleId == 'UPI-AMOUNT-PREFILLED',
      );
      expect(finding.explanation, contains('receive money'));
      expect(finding.evidence, '499');
    });

    test('am=0 still counts as prefilled', () {
      expect(
        ruleIds('upi://pay?pa=shop@okaxis&am=0'),
        contains('UPI-AMOUNT-PREFILLED'),
      );
    });

    test('does not fire when am is absent', () {
      expect(
        ruleIds('upi://pay?pa=shop@okaxis&pn=Shop'),
        isNot(contains('UPI-AMOUNT-PREFILLED')),
      );
    });
  });

  group('UPI-LURE-NOTE', () {
    test('fires on English lure in tn or pn', () {
      expect(
        ruleIds('upi://pay?pa=shop@okaxis&tn=Claim+Cashback'),
        contains('UPI-LURE-NOTE'),
      );
      expect(
        ruleIds('upi://pay?pa=shop@okaxis&pn=Prize+Desk'),
        contains('UPI-LURE-NOTE'),
      );
    });

    test('Hinglish lure: paisa milega', () {
      expect(
        ruleIds('upi://pay?pa=9876543210@ybl&tn=paisa+milega'),
        contains('UPI-LURE-NOTE'),
      );
    });

    test('does not fire on ordinary merchant note', () {
      expect(
        ruleIds('upi://pay?pa=shop@okaxis&pn=Corner+Tea&tn=Two+cups'),
        isNot(contains('UPI-LURE-NOTE')),
      );
    });
  });

  group('UPI-BRAND-MISMATCH', () {
    test('brand mismatch: pn=Amazon Refund pa=9876543210@ybl', () {
      final report = engine.analyze(
        'upi://pay?pa=9876543210@ybl&pn=Amazon+Refund',
      );
      final ids = report.findings.map((f) => f.ruleId).toList();
      expect(ids, contains('UPI-BRAND-MISMATCH'));
      expect(ids, contains('UPI-PERSONAL-VPA'));
      expect(report.verdict, Verdict.dangerous);
    });

    test('brand ok: merchant VPA containing brand token', () {
      expect(
        ruleIds('upi://pay?pa=amazonpay@okaxis&pn=Amazon+Store'),
        isNot(contains('UPI-BRAND-MISMATCH')),
      );
      expect(
        ruleIds('upi://pay?pa=sbi.merchant@sbi&pn=SBI+Desk'),
        isNot(contains('UPI-BRAND-MISMATCH')),
      );
    });

    test('does not fire when pn has no brand name', () {
      expect(
        ruleIds('upi://pay?pa=9876543210@ybl&pn=Rohan+Kirana'),
        isNot(contains('UPI-BRAND-MISMATCH')),
      );
    });
  });

  group('UPI-UNKNOWN-HANDLE', () {
    test('fires on unlisted handle and explains missing is not fraud', () {
      final report = engine.analyze('upi://pay?pa=shop@unknownpsp');
      final finding = report.findings.firstWhere(
        (f) => f.ruleId == 'UPI-UNKNOWN-HANDLE',
      );
      expect(finding.explanation, contains('not proof of fraud'));
      expect(finding.evidence, '@unknownpsp');
    });

    test('does not fire on bundled handle', () {
      expect(
        ruleIds('upi://pay?pa=shop@okaxis'),
        isNot(contains('UPI-UNKNOWN-HANDLE')),
      );
      expect(
        ruleIds('upi://pay?pa=shop@YBL'),
        isNot(contains('UPI-UNKNOWN-HANDLE')),
      );
    });
  });

  group('UPI-PERSONAL-VPA', () {
    test('fires info finding for 10-digit mobile local part', () {
      final report = engine.analyze('upi://pay?pa=9876543210@ybl');
      final finding = report.findings.firstWhere(
        (f) => f.ruleId == 'UPI-PERSONAL-VPA',
      );
      expect(finding.severity, Severity.info);
      expect(report.verdict, Verdict.noFlags);
    });

    test('does not fire on non-10-digit local part', () {
      expect(
        ruleIds('upi://pay?pa=shop123@ybl'),
        isNot(contains('UPI-PERSONAL-VPA')),
      );
      expect(
        ruleIds('upi://pay?pa=12345@ybl'),
        isNot(contains('UPI-PERSONAL-VPA')),
      );
    });
  });

  group('UPI-NON-INR', () {
    test('fires when cu is not INR', () {
      expect(
        ruleIds('upi://pay?pa=shop@okaxis&cu=USD'),
        contains('UPI-NON-INR'),
      );
    });

    test('does not fire when cu is INR or absent', () {
      expect(
        ruleIds('upi://pay?pa=shop@okaxis&cu=INR'),
        isNot(contains('UPI-NON-INR')),
      );
      expect(
        ruleIds('upi://pay?pa=shop@okaxis&cu=inr'),
        isNot(contains('UPI-NON-INR')),
      );
      expect(
        ruleIds('upi://pay?pa=shop@okaxis'),
        isNot(contains('UPI-NON-INR')),
      );
    });
  });

  test('UPI user lists apply to normalized VPA', () {
    const allowEngine = QuishEngine(
      lists: UserLists(allow: {'shop@unknownpsp'}),
    );
    final allowed = allowEngine.analyze('upi://pay?pa=Shop@UnknownPSP');
    expect(allowed.findings.map((f) => f.ruleId), contains('LIST-ALLOW'));
    expect(
      allowed.findings.map((f) => f.ruleId),
      isNot(contains('UPI-UNKNOWN-HANDLE')),
    );

    const denyEngine = QuishEngine(lists: UserLists(deny: {'shop@okaxis'}));
    final denied = denyEngine.analyze('upi://pay?pa=Shop@OkAxis');
    expect(denied.verdict, Verdict.dangerous);
    expect(denied.findings.map((f) => f.ruleId), contains('LIST-DENY'));
  });

  test('raw non-ASCII does not hide lure or brand rules', () {
    final ids = ruleIds('upi://pay?pa=shop@okaxis&pn=Amazon+Refund+é');
    expect(ids, containsAll(['UPI-LURE-NOTE', 'UPI-BRAND-MISMATCH']));
    expect(ids, isNot(contains('UPI-MALFORMED')));
  });

  test('multi-word official brand names trigger the mismatch', () {
    for (final name in [
      'State+Bank+of+India',
      'Axis+Bank',
      'Union+Bank+of+India',
      'Union+Bank',
      'YES+Bank',
      'Bank+of+Baroda',
      'Punjab++National+Bank',
      'India+Post',
      'Blue+Dart',
      'Income+Tax+Department',
    ]) {
      expect(
        ruleIds('upi://pay?pa=abc@ybl&pn=$name'),
        contains('UPI-BRAND-MISMATCH'),
        reason: name,
      );
    }
  });

  test('brand names match whole words only', () {
    for (final name in ['Indiana+Poster', 'Blue+Dartboard', 'Taxis+Banking']) {
      expect(
        ruleIds('upi://pay?pa=abc@ybl&pn=$name'),
        isNot(contains('UPI-BRAND-MISMATCH')),
        reason: name,
      );
    }
    expect(
      ruleIds('upi://pay?pa=sbi.fees@sbi&pn=State+Bank+of+India'),
      isNot(contains('UPI-BRAND-MISMATCH')),
    );
  });

  test('brand token in the VPA must stand as a word', () {
    for (final (name, vpa) in [
      ('LIC', 'republic@okicici'),
      ('LIC', 'licence@okicici'),
      ('SBI', 'asbik@ybl'),
      ('Amazon', 'notamazon@ybl'),
    ]) {
      expect(
        ruleIds('upi://pay?pa=$vpa&pn=$name'),
        contains('UPI-BRAND-MISMATCH'),
        reason: vpa,
      );
    }
    for (final (name, vpa) in [
      ('LIC', 'lic.premium@okicici'),
      ('SBI', 'sbi123@sbi'),
      ('Amazon', 'amazonpay@okaxis'),
    ]) {
      expect(
        ruleIds('upi://pay?pa=$vpa&pn=$name'),
        isNot(contains('UPI-BRAND-MISMATCH')),
        reason: vpa,
      );
    }
  });

  test('lure words with plurals, digits and separators', () {
    for (final note in [
      'Refunds',
      'CashBack2000',
      'electricity_bill',
      'electricity-bill',
      'Instant+Loan',
      'amount+will+be+credited',
    ]) {
      expect(
        ruleIds('upi://pay?pa=shop@okaxis&tn=$note'),
        contains('UPI-LURE-NOTE'),
        reason: note,
      );
    }
  });

  test('ordinary credit and loan wording is not a lure', () {
    expect(
      ruleIds('upi://pay?pa=shop@okaxis&pn=Credit+Society&tn=loan+EMI'),
      isNot(contains('UPI-LURE-NOTE')),
    );
  });
}
