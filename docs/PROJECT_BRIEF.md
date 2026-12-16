# Project Brief: quishcheck

_Owner: coordinator. Written by the architect on 2026-12-16 from the user-approved portfolio set (sources below). Changes need the user's approval._

- **Purpose:** An offline Android app that tells you, before you open or pay, whether a QR code or link looks like phishing ("quishing" = QR phishing), and **explains why** rule by rule. Its India angle is UPI QR fraud: `upi://pay` codes that pre-fill an amount ("scan to receive your refund"), payee names that impersonate a brand, unknown UPI handles, and lure notes.
- **Why it exists (portfolio goal):** to give the owner (who is aiming for junior backend or security roles) one deep Flutter repo with a security story. It shows:
  - a pure-Dart rules engine that is tested heavily (golden corpus, fuzzing, ≥ 90 % coverage)
  - Android platform integration (share-sheet target, camera)
  - local persistence (Drift)
  - a network feature that is opt-in and resistant to SSRF (server-side request forgery)
  - CI and a signed APK release
- **Users and stakeholders:**
  - End users are Android users in India who receive QR codes or links through WhatsApp, SMS, posters or shop counters.
  - Reviewers are recruiters and interviewers, who read the README, install the APK and skim the engine.
  - The user owns the project. Google Antigravity writes the code and tests, and Claude plans and reviews.
- **Deliverables:**
  1. `packages/quish_engine`: a pure-Dart package with zero runtime dependencies, explainable rules for URL, UPI and other QR payloads, and a CLI (`dart run quish_engine:check <text>`).
  2. A Flutter Android app that takes input from scan, paste, share text and share image. It has a verdict screen with per-rule explanations, history, allow and deny lists, settings, and an opt-in redirect expansion.
  3. GitHub Actions CI (analyze, format, test, coverage gate, APK build), and a signed release APK with a SHA-256 checksum on GitHub Releases.
  4. A README with screenshots and a GIF, a threat model, a privacy statement, a LICENSE, and `docs/LEARNING.md` for interview prep.
- **Stack:** Flutter 3.47.4 (stable), Dart 3.13.3, Android only. Riverpod 3, go_router, Drift, mobile_scanner, and a hand-written Kotlin share channel. See `docs/ARCHITECTURE.md` and ADR 0001.
- **Out of scope (v1):**
  - iOS, web and desktop
  - the Play Store and F-Droid
  - any server or cloud API (including the self-hosted check API the research proposed)
  - Hindi localisation
  - analytics, crash reporting and ads
  - opening UPI or payment apps from inside quishcheck
  - live threat-intel feeds (Safe Browsing, PhishTank, and so on)
  - machine-learning classifiers
- **Constraints:**
  - Free tier only: no Play Store fee, no paid APIs, and GitHub Actions only on a public repo.
  - **Fully offline by default.** The only network code is the opt-in redirect expansion, and it is off by default.
  - It must never open a link or payment app on its own.
  - Linux dev host, so the target is Android. Antigravity works one milestone at a time and never pushes.
  - Timebox: about 2 weeks of Antigravity time. The start date is the owner's call (D4).
- **Prior art to name in the README:**
  - `urlvet/urlvet` (url.vet) is a server-side engine with explainable verdicts. quishcheck differs by being on-device, offline, QR-first and UPI-specific.
  - Generic QR scanner apps exist, but they give no explanations and have no UPI rules.
- **Sources:**
  - `job-agent repo (private, local): docs/research/mobile-dotnet-project-ideas.md` §3.2
  - `job-agent repo (private, local): docs/research/mobile-dotnet-project-ideas-critique.md` (binding where the two differ: rename, UPI angle, scope cuts, privacy test, release hygiene)
  - the coordinator brief of 2026-12-16, which restores Drift and opt-in redirect expansion (see "Deviations" in `docs/REQUIREMENTS.md`)
