# QuishCheck Learning & Interview Guide

This guide is written for the owner of this repository. It assumes you are comfortable with Python and JavaScript, and translates Dart, Flutter, Kotlin, and Android concepts into terms you already know.

> [!IMPORTANT]
> **What is not proven yet:** Nothing in this repository has been run on a physical Android phone yet. Two owner decisions also remain open: (1) whether to strip the ML Kit `datatransport` components and `ACCESS_NETWORK_STATE` permission, and (2) how to address the release APK size (78.1 MB against the 40 MB target in NF-7).

---

## 1. One-Page System Tour

QuishCheck is an offline-first Android app that inspects QR codes, shared links, and shared images for phishing and payment-link traps without ever opening them automatically. Think of it like a local static-analysis CLI wrapped in a mobile UI, with an optional, heavily guarded network sandbox for unshortening links.

The architecture splits cleanly into four layers:

1. **Pure Dart Engine (`packages/quish_engine`)**: Zero runtime dependencies, zero `dart:io`, zero Flutter. It takes a raw string (URL, UPI payment URI, or plain text), normalizes it, parses it, runs deterministic rules, and returns a scored `Verdict` with `Finding` items. If you know Python, this is a pure-Python package with no `requests` or `os` imports—just string processing, Unicode normalization, and data tables.
2. **Android Platform Bridge (`android/app/src/main/` and `lib/platform/`)**: Receives `ACTION_SEND` intents (shared text or images) from other Android apps, decodes QR codes on-device via ML Kit, exports history, and gates external URL launches behind `GuardedLauncher`.
3. **Local Persistence (`lib/data/db/app_database.dart`)**: Uses Drift (a type-safe SQLite wrapper, similar to SQLAlchemy or Prisma) to store check history, allow/deny lists, and settings locally on the device.
4. **Opt-in Network Expansion (`lib/net/` and `lib/features/expand/`)**: Disabled by default. Only when the user explicitly enables expansion *and* confirms the dialog does the app resolve DNS, check the resolved IP against `AddressPolicy`, pin the connection to that exact IP, and issue a `HEAD` (or ranged `GET`) request to follow redirects safely.

```
[Camera / Share Intent / Paste]
        │
        ▼
[lib/platform/ + lib/features/check/]  ──►  [packages/quish_engine] (offline, deterministic)
        │                                              │
        │ (optional, user-confirmed)                   ▼
        ▼                                      [Verdict + Findings]
[lib/features/expand/ + lib/net/]                      │
  (DNS -> AddressPolicy -> Pinned IP)                  ▼
                                               [lib/data/db/app_database.dart] (SQLite)
```

---

## 2. Module-by-Module Breakdown

### Pure Dart Engine (`packages/quish_engine`)
- **What it does:** Parses untrusted strings into URLs (`packages/quish_engine/lib/src/url/parsed_url.dart`), IP literals (`packages/quish_engine/lib/src/url/ip_literal.dart`), or UPI payment URIs, decodes Punycode/IDNA (`packages/quish_engine/lib/src/idna/punycode.dart`), and evaluates rules implementing `Rule` (`packages/quish_engine/lib/src/rules/rule.dart`).
- **Key decision:** Keeping the engine in a separate Dart package with zero runtime dependencies. In JavaScript terms, it is like keeping your core validator in a pure-TS npm package with no DOM or Node `fs`/`http` imports so it runs identically in a CLI, a unit test, or a mobile app.
- **What to say in an interview:** "I isolated all phishing detection logic into a zero-dependency Dart package. That guarantees offline determinism, lets me run fast unit tests without booting Flutter, and enforces a strict boundary where the engine can never accidentally make a network call."
- **Where it could break:** Heuristic rules always trade off false positives against false negatives. Aggressive rules (like lure keywords or deep subdomains) can flag legitimate marketing links, while attackers can invent new obfuscation tricks not yet covered by the rule catalog.

```dart
abstract interface class Rule {
  String get id;
  Iterable<Finding> evaluate(RuleContext context);
}
```
*(From `packages/quish_engine/lib/src/rules/rule.dart`)*

### Opt-in Network Sandbox (`lib/net/`)
- **What it does:** Resolves hostnames (`lib/net/resolver.dart`), blocks private/loopback/link-local/metadata IPs (`lib/net/address_policy.dart`), and pins HTTP/HTTPS connections to the vetted IP (`lib/net/safe_http_transport.dart`, `lib/net/raw_secure_socket_adapter.dart`).
- **Key decision:** Pinning the socket connection to the exact `InternetAddress` that passed `AddressPolicy` instead of passing the hostname to a standard HTTP client. Standard clients re-resolve DNS on connect, which opens a Time-of-Check to Time-of-Use (TOCTOU) DNS rebinding window.
- **What to say in an interview:** "To stop SSRF and DNS rebinding, I wrote a custom transport that resolves DNS once, validates the IP against a blocklist—including IPv4-mapped IPv6 addresses—and then connects directly to that pinned IP while still sending the original `Host` header and SNI."
- **Where it could break:** Custom TLS/socket plumbing is harder to maintain than a high-level client like `http` or `dio`. Edge cases in TLS SNI, certificate verification, or IPv6 dual-stack environments could cause legitimate shorteners to fail expansion.

```dart
    // Unwrap IPv4-embedded IPv6 forms and check the inner IPv4 address.
    if (_matchesPrefix(addr, _v6Mapped) || _matchesPrefix(addr, _v6Nat64)) {
      return _isBlockedV4(addr.sublist(12, 16));
    }
```
*(From `lib/net/address_policy.dart`)*

### Platform & Share Bridge (`lib/platform/` and `android/app/src/main/`)
- **What it does:** Receives shared text and images from Android (`lib/platform/share_channel.dart`), decodes QR codes from images (`lib/platform/qr_decoder.dart`), exports history (`lib/platform/exporter.dart`), and guards external URL launches (`lib/platform/guarded_launcher.dart`).
- **Key decision:** Treating every incoming `MethodChannel` map from Android as untrusted data and parsing it into a sealed Dart class (`SharePayload`: `ShareText`, `ShareImage`, `ShareError`). Also requiring an `OpenConfirmation` token before `GuardedLauncher.open` will launch `http`/`https` URLs—and refusing `upi:`, `tel:`, `sms:`, and `intent:` schemes outright.
- **What to say in an interview:** "Android intents and QR payloads are attacker-controlled input. I used a sealed class parser at the platform boundary and a type-level confirmation token (`OpenConfirmation`) so no code path can accidentally launch a URL or payment app without explicit user confirmation."
- **Where it could break:** Android's scoped storage and `ContentResolver` behavior varies across OEMs and Android versions. A sending app can revoke URI permissions or send malformed streams, which is why the Android side copies shared images into the app's cache immediately.

### Local Database (`lib/data/db/app_database.dart`)
- **What it does:** Stores check history (`Checks`), allow/deny lists (`ListEntries`), and key-value settings (`Settings`) in SQLite via Drift.
- **Key decision:** Using Drift with generated type-safe queries (`app_database.g.dart`) and database-level constraints (such as `rawInput.length.isSmallerOrEqualValue(4096)`), rather than raw SQL strings or `SharedPreferences` for structured data.
- **What to say in an interview:** "Drift gives me compile-time checked SQL and easy in-memory testing (`NativeDatabase.memory()`) without needing a device or emulator. I also enforce input length bounds at the schema level."
- **Where it could break:** Schema migrations. Changing columns in `Checks` or `ListEntries` after v1.0.0 requires writing explicit Drift migration steps and testing them against older schema versions.

### CI/CD & Release Signing (`.github/workflows/` and `tool/`)
- **What it does:** Runs formatting, static analysis (`flutter analyze --fatal-infos`), unit tests, banned-API checks (`tool/banned_apis.sh`), and release verification (`tool/verify_release.sh`). Builds signed release APKs on `v*` tags (`.github/workflows/release.yml`).
- **Key decision:** Keeping the release keystore completely out of git and injecting it at build time via GitHub Actions secrets (`QC_KEYSTORE_BASE64`, `QC_KEYSTORE_PASSWORD`, `QC_KEY_ALIAS`, `QC_KEY_PASSWORD`).
- **What to say in an interview:** "Secrets never touch the repository. The release workflow decodes the base64 keystore into a temporary runner directory, builds the signed APK, and verifies the tag matches `pubspec.yaml`."
- **Where it could break:** If the keystore or its passwords are lost, you cannot ship updates to an existing Android app ID. Also, if `flutter analyze` or `dart format` drifts locally, CI will reject the PR.

---

## 3. Deeper Walkthrough: How a URL Travels Through QuishCheck

To see how all four layers fit together, trace what happens when a user shares a suspicious link from another Android app into QuishCheck:

1. **Android Intent to `MethodChannel`**: Android delivers an `ACTION_SEND` intent to `MainActivity`. The Kotlin/Java layer extracts the text (or copies a shared image to the app's cache) and sends a raw map over the platform channel to `lib/platform/share_channel.dart`.
2. **Untrusted Map Parsing**: `parseSharePayload` validates the map's `kind` field and types, returning a `ShareText`, `ShareImage`, or `ShareError`. Nothing is trusted until it is parsed into a `sealed class`.
3. **Engine Analysis**: `lib/features/check/check_controller.dart` passes the string to `QuishEngine.analyze`. Inside `packages/quish_engine`, the input is normalized, classified (`url`, `upi`, or `text`), parsed into `ParsedUrl` (`packages/quish_engine/lib/src/url/parsed_url.dart`), and evaluated against every `Rule` in the catalog.
4. **Scoring & Verdict**: Findings are weighted by severity, filtered against `UserLists` (allowlist/denylist) if suppressible, and combined into a `Verdict` (`safe`, `caution`, `danger`).
5. **Local Persistence**: The result is saved to SQLite via `AppDatabase` (`lib/data/db/app_database.dart`) with a 4096-character cap on `rawInput`.
6. **Optional Link Expansion**: If the user taps "Expand" *and* confirms the dialog, `lib/features/expand/expansion_service.dart` calls `lib/net/safe_http_transport.dart`. Each redirect hop resolves DNS, checks `AddressPolicy`, pins the IP, and issues `HEAD` (or ranged `GET`).
7. **Guarded Launch**: If the user still chooses to open the URL, `ConfirmOpenDialog` (`lib/features/verdict/confirm_open_dialog.dart`) mints an `OpenConfirmation` token and `GuardedLauncher.open` (`lib/platform/guarded_launcher.dart`) launches only `http`/`https` URLs.

---

## 4. 30-Minute Reading Path

If you want to understand the whole codebase in half an hour, read these files in order:

1. **Minutes 1–5 (The Rule Interface):** `packages/quish_engine/lib/src/rules/rule.dart` and `packages/quish_engine/lib/src/rules/url_basic_rules.dart`. Notice how `RuleContext` and `Rule` work—no I/O, just pure functions over parsed data.
2. **Minutes 6–10 (Parsing & Punycode):** `packages/quish_engine/lib/src/url/parsed_url.dart` and `packages/quish_engine/lib/src/idna/punycode.dart`. See how the engine handles weird schemes, userinfo, and internationalized domain names.
3. **Minutes 11–16 (SSRF & DNS Rebinding Defense):** `lib/net/address_policy.dart` and `lib/net/safe_http_transport.dart`. Focus on `isBlocked` (including IPv4-mapped IPv6) and how `HttpTransport` pins the `InternetAddress`.
4. **Minutes 17–21 (Platform Boundary & Guarded Launch):** `lib/platform/share_channel.dart` and `lib/platform/guarded_launcher.dart`. See how `parseSharePayload` validates untrusted maps and how `OpenConfirmation` prevents accidental launches.
5. **Minutes 22–26 (Database & Expansion Service):** `lib/data/db/app_database.dart` and `lib/features/expand/expansion_service.dart`. See how Drift tables are defined and how the UI layer calls `lib/net/`.
6. **Minutes 27–30 (Guardrails & CI):** `tool/banned_apis.sh` and `.github/workflows/release.yml`. See how the repo enforces its own architectural rules automatically.

---

## 4. Interview Q&A (26 Questions)

**Q1. Why did you put the detection logic in a separate `quish_engine` package instead of inside `lib/`?**
Separating `quish_engine` into its own pure-Dart package with zero runtime dependencies guarantees that detection logic can never import Flutter, `dart:io`, or any network library. It also makes the engine fast to test with `dart test` in milliseconds without booting the Flutter test harness, and lets us run it as a standalone CLI.

**Q2. How does Punycode work, and why does a phishing checker care about it?**
Punycode encodes Unicode domain names (like Cyrillic or accented characters) into ASCII strings prefixed with `xn--` so DNS can route them. Attackers use homograph attacks—registering a domain with a Cyrillic "а" that looks identical to Latin "a"—to impersonate banks or payment sites. Our engine decodes `xn--` labels and flags mixed-script or confusable characters.

**Q3. Why does link expansion use `HEAD` first and then a ranged `GET`?**
A `HEAD` request asks the server for headers (including `Location` for redirects) without downloading the response body, which saves bandwidth and avoids pulling down malicious payloads. Some servers or CDNs reject `HEAD` with `405 Method Not Allowed`, so we fall back to a `GET` with `Range: bytes=0-0` to fetch at most one byte.

**Q4. How do you stop DNS rebinding attacks during link expansion?**
A normal HTTP client resolves DNS when you pass it a URL, and if you check the IP separately, an attacker with a 0-second TTL can return a public IP during the check and `127.0.0.1` when the client connects. Instead, `SafeHttpTransport` resolves DNS once, checks the IP against `AddressPolicy`, and then connects directly to that pinned `InternetAddress` while sending the original `Host` header and TLS SNI.

**Q5. Why did you choose Drift over raw SQLite or `SharedPreferences`?**
`SharedPreferences` is only meant for small key-value settings, not structured queryable history or allow/deny lists. Drift gives us compile-time type-safe SQL queries, schema-level constraints like the 4096-character cap on `rawInput`, and `NativeDatabase.memory()` for fast, isolated widget tests.

**Q6. How do you prove that the app makes no network calls by default?**
First, `packages/quish_engine` has zero dependencies and no `dart:io` imports. Second, `tool/banned_apis.sh` runs in CI and fails the build if `dart:io`, `HttpClient`, `Socket`, or `InternetAddress` appear anywhere outside `lib/net/`. Third, `lib/net/` is only reachable from `lib/features/expand/`, which requires both a user setting and an explicit confirmation dialog.

**Q7. How is the release APK signed, and why is the keystore never in git?**
The release APK is signed in GitHub Actions using a keystore stored as base64 in repository secrets (`QC_KEYSTORE_BASE64`) along with its alias and passwords. Putting a keystore in git—even in a private repo—means anyone with repo history access could sign malicious updates as your app.

**Q8. What are the false-positive trade-offs in your rule engine?**
Phishing rules like "deep subdomains," "lure keywords," or "non-standard port" catch real attacks, but they can also fire on legitimate marketing links, tracking URLs, or developer staging servers. That is why we separate findings by severity, score them cumulatively rather than blocking on a single low-severity hit, and mark certain rules as suppressible via the user's allowlist.

**Q9. What happened with the first shared image when the app was closed?**
When another app shares an image via Android `ACTION_SEND`, it passes a `content://` URI with temporary read permission tied to that intent. If the user's app is cold-started or takes time to process, or if the sending app revokes permission, reading the URI later fails. Copying the shared image into our app's own cache directory immediately on receipt solved this.

**Q10. How could a sending app crash or hang the image copy?**
A malicious or buggy sending app could share a `content://` URI pointing to a multi-gigabyte file or an infinite stream, which would exhaust memory or disk if copied naively. We enforce size limits and return a typed `ShareErrorCode.tooLarge` or `ShareErrorCode.unreadable` through `parseSharePayload` instead of crashing.

**Q11. Why did IPv6 addresses need special handling in `AddressPolicy`?**
IPv6 has formats that embed an IPv4 address inside an IPv6 address, such as IPv4-mapped (`::ffff:127.0.0.1`) and NAT64 (`64:ff9b::127.0.0.1`). If you only check IPv6 prefixes, an attacker can wrap `127.0.0.1` or `169.254.169.254` in IPv6 notation and bypass the IPv4 blocklist. `AddressPolicy._isBlockedV6` unwraps those 4 bytes and runs `_isBlockedV4` on them.

**Q12. Why did we worry about the app connecting to the very address it checked?**
If the app's own `SafeHttpTransport` connects to a redirect target, an attacker could point a QR code at `http://169.254.169.254/latest/meta-data/` or a local router IP on the user's Wi-Fi. That turns the user's phone into an SSRF proxy. `AddressPolicy` blocks loopback, private, link-local, metadata, and multicast ranges before any socket opens.

**Q13. Why are `upi:`, `tel:`, `sms:`, and `intent:` links copy-only?**
Launching a payment app or dialer automatically—or even with one tap—can trick a user into approving a payment or calling a premium/scam number. `GuardedLauncher.open` strictly allows only `http` and `https` schemes with a non-empty host and no `userinfo`, forcing everything else to be copy-only.

**Q14. What is `OpenConfirmation`, and why use a wrapper class instead of a `bool`?**
`OpenConfirmation.confirmed(uri)` is a value type produced only by `ConfirmOpenDialog`. In Dart (like TypeScript), using a dedicated type instead of a raw `bool` or `Uri` makes it impossible for a developer to call `GuardedLauncher.open(uri)` by mistake without going through the confirmation dialog.

**Q15. How does Dart's `sealed class` compare to TypeScript or Python?**
In `lib/platform/share_channel.dart`, `SharePayload` is a `sealed class` with `ShareText`, `ShareImage`, and `ShareError` subclasses. It works just like a discriminated union in TypeScript (`type SharePayload = ShareText | ShareImage | ShareError`): the Dart compiler enforces exhaustive `switch` statements so you cannot forget to handle an error case.

**Q16. Why is `print` and `debugPrint` banned in `lib/`?**
In a security app, printing debug statements can leak user-scanned URLs, VPAs, or raw exception messages into Android's `logcat`, which other apps or ADB tools can read. Banning `print` and `debugPrint` in `lib/` prevents accidental data leaks.

**Q17. Why does `GuardedLauncher` reject URLs with `userInfo` (like `https://user:pass@example.com`)?**
Attackers use `userinfo` to disguise the real host—for example, `https://paypal.com@evil.example/`. A user glancing at the left side of the URL sees `paypal.com`, while the browser or app actually connects to `evil.example`.

**Q18. How do you test network expansion without hitting the internet?**
All `lib/net/` tests bind local loopback servers (`127.0.0.1` or `::1`) using `AddressPolicy.forTests()` (which explicitly allows loopback for tests only) and a fake `Resolver`. That way we test real TLS, redirects, timeouts, and IP pinning offline in CI.

**Q19. What is `flutter analyze --fatal-infos` and why use it?**
`flutter analyze` is Dart's static analyzer (similar to `eslint` + `tsc` in JS, or `mypy` + `ruff` in Python). Adding `--fatal-infos` treats even minor lint hints as build failures, and banning `// ignore:` comments forces us to fix issues rather than silence them.

**Q20. Why does the engine normalize input before running rules?**
Attackers obfuscate URLs with whitespace, tabs, newlines inside schemes (`jav\tascript:`), or mixed-case schemes (`JAVASCRIPT:`). Normalizing the input first ensures every rule sees a canonical form and cannot be bypassed by simple encoding tricks.

**Q21. What is the difference between `Riverpod` without codegen and with codegen?**
Riverpod is Flutter's state management and dependency injection library (similar to React Context + hooks, or Zustand). We use Riverpod 3 without code generation (`Provider`, `NotifierProvider`), which means slightly more boilerplate but no `build_runner` step for state providers and simpler stack traces.

**Q22. Why did we avoid `receive_sharing_intent` and `permission_handler`?**
Third-party plugins for sharing intents and permissions often pull in extra Android permissions or native code we do not need, or lag behind Android SDK changes. Writing a small, focused `MethodChannel` in `lib/platform/share_channel.dart` keeps the attack surface minimal and auditable.

**Q23. What is `build_runner` doing in this project?**
`build_runner` is Dart's code-generation tool. We use it only for Drift (`app_database.g.dart`) to generate type-safe SQLite table classes and queries, and we commit the generated file so CI and other developers do not have to wait for codegen on every build.

**Q24. What is not yet verified in this project?**
No build has been run on a physical Android device yet—all verification so far is unit tests, widget tests, static analysis, and local loopback tests. Additionally, the owner still needs to decide on stripping ML Kit `datatransport` / `ACCESS_NETWORK_STATE` and whether the 78.1 MB APK size is acceptable against the 40 MB NF-7 target.

**Q25. How would you explain `QuishCheck` to a non-technical recruiter in 30 seconds?**
"QuishCheck is an offline-first Android app I built to catch phishing QR codes and malicious payment links before you open them. Instead of blindly launching a browser or payment app, it analyzes the link locally on your phone using a custom rule engine and flags traps like lookalike domains or hidden redirects."

**Q26. If you had to add a new phishing rule tomorrow, what files would you touch?**
I would add the rule metadata to `packages/quish_engine/lib/src/rules/catalog.dart`, implement the `Rule` class in `packages/quish_engine/lib/src/rules/`, register it in the rule list, and write unit tests in `packages/quish_engine/test/rules/`. Because the engine is isolated, I wouldn't need to touch `lib/` or `android/` at all.

**Q27. How does `dart:io` confinement work in practice?**
`tool/banned_apis.sh` scans `lib/` and `packages/quish_engine/` for `dart:io`, `HttpClient`, `Socket`, and `InternetAddress`, failing the build if any appear outside `lib/net/`. Even comments mentioning those words outside `lib/net/` are flagged, which keeps the boundary crystal clear.

**Q28. What is the role of `lib/features/verdict/verdict_page.dart`?**
`VerdictPage` renders the risk score, severity-sorted findings, and action buttons (copy, expand, or open with confirmation). It never executes any network call or URL launch on its own; it only dispatches user-confirmed actions.

**Q29. How do widget tests avoid touching the filesystem or real timers?**
Widget tests pass `NativeDatabase.memory(closeStreamsSynchronously: true)` to `AppDatabase` so SQLite runs entirely in RAM and closes cleanly. They also avoid real `Future.delayed` timers and use mocked or fake services for platform channels.

**Q30. Why does `GuardedLauncher` check `uri.hasAuthority` and `uri.host.isEmpty`?**
A malformed URL like `https:///path` has an `https` scheme but no host, which different browsers or Android intent handlers might interpret unpredictably. Checking `uri.hasAuthority && uri.host.isNotEmpty` ensures we only ever hand a well-formed host to the OS.

**Q31. How does `AddressPolicy` handle scoped IPv6 addresses like `fe80::1%eth0`?**
`AddressPolicy.isBlocked` immediately rejects any address containing `%` before even checking prefixes. Scoped link-local addresses only make sense on a local interface and should never be reachable from a link-expansion request.

**Q32. Why does `release.yml` verify that the git tag matches `pubspec.yaml`?**
Before building a release APK, `.github/workflows/release.yml` extracts the version from `pubspec.yaml` and checks that `GITHUB_REF_NAME` equals `v<version>`. That prevents accidentally shipping a tagged release whose app version metadata is stale.

**Q33. How does `QuishEngine` handle `URL-HYPHEN-HEAVY` right now?**
Right now `packages/quish_engine/lib/src/rules/exercise_rule.dart` is a stub that returns no findings and is not registered in the rule catalog. Its unit tests in `packages/quish_engine/test/rules/exercise_rule_test.dart` are marked `skip: 'U-4 exercise for the user'` so the owner can implement the rule as a hands-on exercise.

**Q34. What is the purpose of `lib/app/router.dart`?**
`lib/app/router.dart` configures `go_router` for declarative navigation between the home scanner, verdict screen, history, allow/deny lists, privacy page, and settings. Having a single router file makes deep-link or share-intent navigation predictable and easy to audit.

**Q35. Why does `tool/verify_release.sh` exist alongside CI?**
`tool/verify_release.sh` packages the local release-readiness checks—formatting, static analysis, tests, and banned-API scans—into a single command. It lets the developer catch the exact same failures locally before pushing a tag to GitHub Actions.

---

## 5. Things I'd Do Next

1. **Run on a physical Android device:** Test camera scanning, cold-start `ACTION_SEND` image sharing, and `GuardedLauncher` across real OEMs.
2. **Resolve the two open owner decisions:** Decide whether to strip ML Kit `datatransport` + `ACCESS_NETWORK_STATE` and whether to split ABIs (`--split-per-abi`) to bring the 78.1 MB APK under the 40 MB NF-7 target.
3. **Complete the `U-4` exercise:** Implement `URL-HYPHEN-HEAVY` in `packages/quish_engine/lib/src/rules/exercise_rule.dart` and unskip `packages/quish_engine/test/rules/exercise_rule_test.dart`.
4. **Add more real-world QR edge cases:** Test vCard, Wi-Fi, and multi-line text QR payloads on physical cameras.
