import 'package:quish_engine/quish_engine.dart';
import 'package:test/test.dart';

void main() {
  List<Finding> findingsFor(
    String input, {
    UserLists lists = UserLists.empty,
  }) => QuishEngine(lists: lists).analyze(input).findings;

  group('URL-HYPHEN-HEAVY (U-4 exercise)', () {
    test('positive: fires when a host label has 3 or more hyphens', () {
      final findings = findingsFor(
        'https://pay-secure-login-verify.example.com/',
      );
      expect(findings.any((f) => f.ruleId == 'URL-HYPHEN-HEAVY'), isTrue);
    }, skip: 'U-4 exercise for the user');

    test('negative: does not fire when no host label has 3 hyphens', () {
      final findings = findingsFor('https://example.com/a-b-c-d');
      expect(findings.any((f) => f.ruleId == 'URL-HYPHEN-HEAVY'), isFalse);
    }, skip: 'U-4 exercise for the user');

    test('boundary: 2 hyphens does not fire, 3 hyphens fires', () {
      expect(
        findingsFor('https://a-b-c.example.com/')
            .any((f) => f.ruleId == 'URL-HYPHEN-HEAVY'),
        isFalse,
      );
      expect(
        findingsFor('https://a-b-c-d.example.com/')
            .any((f) => f.ruleId == 'URL-HYPHEN-HEAVY'),
        isTrue,
      );
    }, skip: 'U-4 exercise for the user');

    test('punycode: xn-- prefix hyphens do not count toward threshold', () {
      // xn--a-b-c has 2 hyphens after xn--, so it should not fire.
      expect(
        findingsFor('https://xn--a-b-c.example.com/')
            .any((f) => f.ruleId == 'URL-HYPHEN-HEAVY'),
        isFalse,
      );
      // xn--a-b-c-d has 3 hyphens after xn--, so it should fire.
      expect(
        findingsFor('https://xn--a-b-c-d.example.com/')
            .any((f) => f.ruleId == 'URL-HYPHEN-HEAVY'),
        isTrue,
      );
    }, skip: 'U-4 exercise for the user');

    test('suppressible: allowlisted host suppresses the finding', () {
      final findings = findingsFor(
        'https://a-b-c-d.example.com/',
        lists: const UserLists(allow: {'a-b-c-d.example.com'}),
      );
      expect(findings.any((f) => f.ruleId == 'URL-HYPHEN-HEAVY'), isFalse);
    }, skip: 'U-4 exercise for the user');
  });
}
