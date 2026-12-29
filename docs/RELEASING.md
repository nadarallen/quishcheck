# Releasing quishcheck

Release signing is performed in GitHub Actions using secrets configured by the repository owner. Never commit keystores, `key.properties`, or passwords to the repository.

## U-1: Generate the release keystore

Run this outside the repository:

```sh
keytool -genkeypair -v -keystore ~/quishcheck-release.jks -alias quishcheck -keyalg RSA -keysize 4096 -validity 10000
```

Back up `~/quishcheck-release.jks` and its passwords offline in a secure location. Losing the keystore means existing users will not be able to upgrade future releases.

## U-2: Configure GitHub Actions secrets

Set the four required secrets using the GitHub CLI. Type passwords at the interactive prompt rather than passing them on the command line:

```sh
base64 -w0 ~/quishcheck-release.jks | gh secret set QC_KEYSTORE_BASE64
gh secret set QC_KEYSTORE_PASSWORD
gh secret set QC_KEY_ALIAS
gh secret set QC_KEY_PASSWORD
```

## U-3: Tag and push

Ensure `pubspec.yaml` has the target version (for example `1.0.0+1` for tag `v1.0.0`), then create an annotated tag and push it:

```sh
git tag -a v1.0.0 -m "Release v1.0.0"
git push origin v1.0.0
```

Pre-release tags (for example `v1.0.0-rc.1`) automatically mark the GitHub Release as a pre-release.

## Verifying the release

1. Watch the **Release** workflow in GitHub Actions until it completes.
2. Download `quishcheck-<tag>.apk` and `quishcheck-<tag>.apk.sha256` from the GitHub Release.
3. Verify the checksum and signing certificate locally:

```sh
bash tool/verify_release.sh quishcheck-<tag>.apk quishcheck-<tag>.apk.sha256
```

Note that sideloaded APKs may trigger a Google Play Protect warning because the app is distributed outside the Play Store.

## If a release goes wrong

1. Delete the broken GitHub Release and remote tag:
   ```sh
   gh release delete v1.0.0 --yes
   git push origin :refs/tags/v1.0.0
   git tag -d v1.0.0
   ```
2. Fix the issue on `main`, re-tag, and push again.
