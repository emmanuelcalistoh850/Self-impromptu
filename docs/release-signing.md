# WilK Tech Android release signing runbook

## Why this matters
The Android release keystore is the identity used to sign production builds. Every future update to an installed production copy must use the same signing identity. Losing the keystore or generating a replacement can block upgrades.

Never commit the keystore, base64-encoded keystore, passwords, `key.properties` or exported credentials to GitHub.

## 1. Generate a keystore in Termux
Install a Java runtime and create a private key:

```sh
pkg update
pkg install openjdk-17
mkdir -p ~/wilktech-signing
cd ~/wilktech-signing
keytool -genkeypair -v \
  -keystore wilktech-release.jks \
  -storetype JKS \
  -keyalg RSA -keysize 4096 \
  -validity 10000 \
  -alias wilktech-release
```

Choose strong, unique store and key passwords. Keep them in a password manager or another secure offline location. Do not reuse your GitHub password. Record the alias exactly as entered.

Protect the local file:

```sh
chmod 600 wilktech-release.jks
```

## 2. Validate and back up the keystore
Confirm that the keystore and alias can be read:

```sh
keytool -list -v -keystore wilktech-release.jks -alias wilktech-release
```

Make at least two secure copies of the original `wilktech-release.jks` file outside the phone. Store the password and alias separately. Do not rely on a copy kept only in the same device that stores the app.

Do not regenerate the keystore after production release begins. The original is permanent release infrastructure.

## 3. Encode the keystore for GitHub Actions
Create a single-line base64 value:

```sh
base64 wilktech-release.jks | tr -d '\n' > wilktech-release.jks.base64
```

Open the base64 file in Termux and copy its entire contents for the GitHub secret. Treat this value as the keystore itself; it is sensitive.

## 4. Configure repository secrets
In the GitHub repository, open **Settings → Secrets and variables → Actions → New repository secret** and create the following four secrets:

| Secret name | Value |
| --- | --- |
| `ANDROID_KEYSTORE_BASE64` | Entire single-line base64 content |
| `ANDROID_KEYSTORE_PASSWORD` | Keystore store password |
| `ANDROID_KEY_ALIAS` | Alias, for example `wilktech-release` |
| `ANDROID_KEY_PASSWORD` | Key password |

Never place these values in a commit, workflow YAML, issue, pull request or chat message. Do not paste passwords into build logs.

## 5. Run the signed release workflow
The workflow is `.github/workflows/release-android.yml`.

Run it in either of these ways:
- Push a version tag beginning with `v`, such as `v1.0.0`.
- Open Actions → Build signed Android release → Run workflow, then set `build_signed_release=true`.

The job validates the secrets and keystore, runs analysis and tests, then builds:
- `app-release.apk` — installable signed Android package.
- `app-release.aab` — Android App Bundle for a supported publishing channel.

The artifact is uploaded as `self-impromptu-android-release`.

The release workflow should fail early when secrets are missing or the keystore cannot be opened. Do not bypass those checks or switch to a fresh signing key to make a build pass.

## 6. Release continuity
Before distributing a signed APK:
1. Verify the package ID remains `com.wilktech.self_impromptu`.
2. Record the version name/code and commit SHA.
3. Record the signing-certificate fingerprint from `keytool -list -v`.
4. Save SHA-256 hashes for the APK and AAB.
5. Keep the exact keystore and credentials used for this release.
6. Verify the signed build upgrades an earlier signed build without uninstalling and without losing app data.
7. Export and verify a Self Impromptu data backup before upgrade testing.

Debug builds and production-signed builds have different signing identities. Do not attempt to treat debug artifacts as production upgrade packages.
