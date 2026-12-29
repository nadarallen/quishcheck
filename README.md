# quishcheck

> **Where the code is:** this page describes the newest version, on the [`t3/quishcheck-m3`](https://github.com/nadarallen/quishcheck/tree/t3/quishcheck-m3) branch. The `main` branch still has an earlier version, so check out that branch to run what you see here.

Offline-first Android QR and link risk checker. Scan a QR code, paste a link, or share text from another app to inspect URLs and UPI payment requests before you open or pay.

![quishcheck demo](docs/media/demo.gif)

## Screenshots

| Home | Dangerous URL verdict | UPI amount-prefill verdict |
|---|---|---|
| ![Home screen showing Scan QR button and text input](docs/media/home.png) | ![Verdict screen showing a Dangerous URL with findings](docs/media/verdict-url.png) | ![Verdict screen showing a Dangerous UPI payment request with pre-filled amount](docs/media/verdict-upi.png) |

| History | Settings | Redirect expansion |
|---|---|---|
| ![History screen listing checked items](docs/media/history.png) | ![Settings screen with history and link expansion toggles](docs/media/settings.png) | ![Verdict screen showing the redirect expansion chain](docs/media/expansion.png) |

| Allow and deny lists | Before the first scan | Home, dark | Verdict, dark |
|---|---|---|---|
| ![Lists screen with an allow list and a deny list](docs/media/lists.png) | ![Scan screen that explains the camera use before it asks for access](docs/media/scanner.png) | ![Home screen in the dark theme with recent checks](docs/media/home-dark.png) | ![Dangerous UPI payment request in the dark theme](docs/media/verdict-dark.png) |

*Taken from the release build on an Android 14 emulator. All links and payment IDs are made up, except github.com in the redirect picture and in the dark home page.*

## Features

- **Three ways in:** scan a QR code, paste text, or share it from another app.
- **A clear verdict** with every finding, how serious it is, and why it matters.
- **UPI payment requests:** finds pre-filled amounts, lure wording, and names that don't match the payment ID.
- **Links:** finds lookalike and misspelled names, hidden targets, risky endings, app downloads, and shorteners.
- **Redirects on request:** follow a short link step by step, only after you turn it on and confirm it for that link.
- **Your own lists:** always allow or always flag a site or payment ID.
- **History** you can search, share, and delete, with a time limit you choose, or turn off.
- **Light and dark theme**, large text, and screen reader labels.

## Download

The first release (`v1.0.0`) is being prepared. APKs and SHA-256 checksums will be published on the [Releases](https://github.com/nadarallen/quishcheck/releases) page.

## Verify the APK

Sideloaded APKs trigger an Android **Play Protect** warning because the app is not distributed through the Play Store. Before installing, verify both the SHA-256 checksum and the signing certificate:

```sh
sha256sum -c quishcheck-v1.0.0.apk.sha256
apksigner verify --print-certs quishcheck-v1.0.0.apk
```

You can also run the helper script in this repository:

```sh
./tool/verify_release.sh quishcheck-v1.0.0.apk quishcheck-v1.0.0.apk.sha256
```

## Privacy

- **Offline by default:** Nothing is sent over the network unless you turn on link expansion in Settings **and** confirm the dialog for that specific link.
- **Link expansion:** When enabled and confirmed, the app contacts the link's server (`HEAD`, or `GET` for one byte if the server refuses `HEAD`) to follow redirects without loading page bodies. That server sees your IP address.
- **ML Kit barcode scanner:** The bundled `mobile_scanner` library includes Google ML Kit / `datatransport` components that may send usage data to Google when network is available. Whether to remove those components is under review.

## How it works

```mermaid
flowchart LR
  Input["QR scan / Share sheet / Paste"] --> Engine["quish_engine (offline)"]
  Engine --> Verdict["Verdict + Findings"]
  Verdict -->|"User opts in + confirms"| Expand["HEAD / 1-byte GET redirect check"]
  Expand --> Verdict
```

What happens to one code:

1. **Read.** The app reads a QR code with the camera or from a shared or chosen picture, or takes text you paste or share. Nothing is opened.
2. **Recognise.** The engine decides what it is: a link, a UPI payment request, a phone number, an SMS, a Wi-Fi login or plain text.
3. **Take it apart.** For a link, that is the real host name, including names written in other alphabets. For a payment, it is the payee, the amount and the note.
4. **Run the rules.** Each rule looks for one trick from the table below, and gives a finding with a weight and a reason.
5. **Apply your lists.** A site or payment ID you always flag is raised. One you always allow drops the findings that may be dropped.
6. **Give a verdict.** The weights are added up, to at most 100, and any critical finding makes the verdict Dangerous. The page shows the result with every reason. If history is on, it is saved on the phone.

Steps 2 to 5 use only data that is already on the phone, so they work without internet. quishcheck's own code goes online only to follow a link's redirects, and only after you turn that on and confirm it. See [Privacy](#privacy) about the scanner library.

| Part | What it does | Code |
|---|---|---|
| Engine | Recognising, parsing, rules, score. Pure Dart, no network | `packages/quish_engine` |
| Input | Camera, pictures, share and paste | `lib/features/input`, `lib/features/home` |
| Verdict and history pages | Shows findings, copy, guarded open, search | `lib/features/verdict`, `lib/features/history` |
| Storage | History, lists and settings in a local database | `lib/data` |
| Redirect check | The only app code that uses the network | `lib/net`, `lib/features/expand` |

### Rules

All risk rules live in `packages/quish_engine`. See [docs/ARCHITECTURE.md](docs/ARCHITECTURE.md), [packages/quish_engine/README.md](packages/quish_engine/README.md), and [packages/quish_engine/data/SOURCES.md](packages/quish_engine/data/SOURCES.md) for the full rule catalogue and data sources.

| Category | Rule IDs | What it checks |
|---|---|---|
| Input | `INPUT-TOO-LONG`, `INPUT-BIDI-CONTROL` | Oversized payloads and hidden bidi override/control characters |
| URL & Host | `URL-SCHEME-DANGEROUS`, `URL-SCHEME-HTTP`, `URL-HOST-IP`, `URL-USERINFO`, `URL-NONSTD-PORT`, `URL-ENCODED-HOST`, `URL-IDN-PUNYCODE`, `URL-IDN-MIXED-SCRIPT`, `URL-CONFUSABLE-BRAND`, `URL-SHORTENER`, `URL-TLD-RISKY`, `URL-TYPOSQUAT`, `URL-BRAND-*`, `URL-DEEP-SUBDOMAINS`, `URL-LONG-HOST`, `URL-LURE-KEYWORDS`, `URL-APK-DOWNLOAD`, `URL-UNPARSABLE` | Dangerous schemes, IP/encoded hosts, IDN/confusable spoofing, brand typosquatting, shorteners, risky TLDs, lure paths, and APK downloads |
| UPI | `UPI-MALFORMED`, `UPI-DUPLICATE-PARAM`, `UPI-AMOUNT-PREFILLED`, `UPI-LURE-NOTE`, `UPI-BRAND-MISMATCH`, `UPI-UNKNOWN-HANDLE`, `UPI-PERSONAL-VPA`, `UPI-NON-INR` | Malformed VPAs, duplicate params, pre-filled amounts, lure notes, brand mismatches, unknown handles, and non-INR currencies |
| Deep Links & Text | `PAY-DEEPLINK`, `TXT-SMS-PREFILLED`, `TXT-TEL`, `TXT-WIFI-OPEN`, `TXT-EMAIL`, `TXT-PLAIN` | Payment deep links, pre-filled SMS, telephone, open Wi-Fi, email, and plain text |
| User Lists | `LIST-DENY`, `LIST-ALLOW` | User deny list (critical) and allow list (drops suppressible findings) |

## Why not url.vet / generic scanners?

- **Offline-first:** Generic link scanners send every URL to a remote server. `quishcheck` runs its checks locally on the phone with zero network calls by default.
- **UPI & QR focused:** Generic scanners rarely inspect Indian UPI payment parameters (`am`, `pn`, `pa` handle mismatches) or enforce copy-only handling for payment deep links.
- **No automatic opening:** `quishcheck` never opens a link or launches a payment app by itself.

## Build from source

### Toolchain

Pinned to Flutter `3.47.9` / Dart `3.13.7` (see `.tool-versions`).

### Commands

```sh
flutter pub get
dart run build_runner build --delete-conflicting-outputs
flutter build apk --release
```

To take the home and verdict screenshots and the demo GIF again on a running emulator or phone with `adb` and `ffmpeg`:

```sh
./tool/capture_media.sh
```

## Testing

- **Engine:** `cd packages/quish_engine && dart test` (coverage gate: 90% lines)
- **App:** `flutter test` (353 app tests, 19 Android unit tests; coverage gate: 60% lines)

## Limitations

- **APK size:** The universal release APK is 78.1 MB (above the 40 MB target in NF-7; under review).
- **Hardware testing:** Verified on an Android 14 emulator; not yet tried on a physical phone.
- **Heuristic rules:** Rules are heuristics, so a clean verdict is not a guarantee of safety.
- **What is not detected:** See [docs/THREAT_MODEL.md](https://github.com/nadarallen/quishcheck/blob/t3/quishcheck-m3/docs/THREAT_MODEL.md) for out-of-scope threats and residual risks.

## Developer

Export the Drift database schema:

```sh
dart run drift_dev schema dump lib/data/db/app_database.dart drift_schemas/drift_schema_v1.json
```

## License

Licensed under the MIT License. See [LICENSE](LICENSE), [SECURITY.md](https://github.com/nadarallen/quishcheck/blob/t3/quishcheck-m3/SECURITY.md), and [THIRD_PARTY_NOTICES.md](https://github.com/nadarallen/quishcheck/blob/t3/quishcheck-m3/THIRD_PARTY_NOTICES.md).
