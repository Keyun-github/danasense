# Phase 6 Part 3: Android Release Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** DanaSense, signed with the user's own key, runs on the user's phone, signs in with Google, and can be updated
without signing in again.

**Architecture:** Gradle signs a release only with the key in a folder outside the repo, and stops when it is not
there. A small script makes that key, so that the password is typed by the user and seen by no one else. The app is
taken out of every kind of Android backup. Installing goes over the USB cable with `adb install -r`.

**Tech Stack:** Gradle (Kotlin DSL), Android manifest and XML resources, bash, `keytool`, Deno tests, adb. No new
packages.

**Spec:** `docs/superpowers/specs/2026-12-24-fase-6-budget-laporan-rilis-design.md` (§3 number 5, §5, §12).

**Who does what:** Tasks 1–4 need nothing from the user. Tasks 5 and 6 need the user at the laptop, with the phone and
a USB cable.

## Global Constraints

- The key, its password and `key.properties` never enter the repo, a log or this conversation. Claude does not open
  `~/DanaSense-Kunci/key.properties`, does not ask for the password and does not type it.
- The user creates the OAuth client in Google Cloud. Claude only supplies the values to fill in.
- `com.danasense.app` is never uninstalled, on the emulator or on the phone, without the user's yes: it signs them out.
- No change to the database, the cloud or `pubspec.yaml` dependencies. Docker is not used.
- Texts of the script and the guide in Indonesian. Code and comments in English.
- No commits while working: the user says when. Branch `development`.

## Choices this plan adds to the spec

For the user to check while reading. Once approved, they are written into the spec in Task 4.

1. **The key lives in `~/DanaSense-Kunci/`, outside the repo.** The spec also allows an ignored place inside it, but
   `git clean -fdx` deletes ignored files, and a lost key cannot be made again.
2. **A script makes the key.** It asks for the password without showing it, refuses to replace a key that exists, and
   writes `key.properties` readable by this laptop account only. The password is at least 12 characters: letters,
   digits, `-`, `_` and `.`, because other characters mean something in that file.
3. **The password is also stored in `key.properties` on the laptop.** That is Flutter's documented way, and a build
   needs it. Whoever can use this laptop account can therefore sign as DanaSense. They cannot read the user's data
   with it.
4. **Switching off `allowBackup` is not enough.** From Android 12 some phones still copy the app's data to a new phone.
   A rules file therefore also excludes everything from cloud backup, phone-to-phone transfer and transfer to an
   iPhone. On a new phone the user signs in once again; the data comes from the cloud.
5. **Updates go with `adb install -r`, never with `flutter install`.** `flutter install` removes the old app first, and
   with it the sign-in.
6. **One APK for every kind of phone** (about 61 MB instead of 22 MB). Over a cable the size does not matter, and nobody
   has to know the phone's processor.

## Review Focus

1. A release build shrinks the code (R8). Something that is only looked up at run time works in every test so far and
   breaks in the release: sign-in, photo, CSV. → Task 3, the whole table on a release build.
2. The key is lost or overwritten: the app can then never be updated, only removed and installed again. → Task 4
   `refuses to replace a key`, Task 5 step 3 (the copy is proven to be the same).
3. The phone refuses the cable: Samsung's Auto Blocker, Xiaomi's "Install via USB", or a DanaSense with another key.
   → the guide's table (Task 4), Task 6 step 2.
4. Google refuses the sign-in although everything is right: the SHA-1 belongs to another key, or the new client is not
   active yet. → Task 5 step 4 compares the SHA-1 of the APK itself, Task 6 step 4.
5. An update signs the user out or is refused. → Task 6 step 6 installs a second time over the first.

## Tried while writing this plan (24 December 2026)

- Today a release is silently signed with the debug key: SHA-1 `45:DB:…:71:CD`.
- The guard of Task 1 stops a build without a key in 2 seconds, with its own message. With a throwaway key the APK
  carries that key. A profile build needs no key. The file was put back afterwards.
- A release asks for no dangerous permission: internet, network state, biometric (from Google sign-in).
- Installing with ADB needs no registration, also in Indonesia after 30 September 2026
  (developer.android.com/developer-verification/guides/faq).

## File Structure

```
app/android/app/build.gradle.kts                         release signing, and the stop without a key
app/android/app/src/main/AndroidManifest.xml             + allowBackup, dataExtractionRules
app/android/app/src/main/res/xml/data_extraction_rules.xml   excludes everything, three times
app/test/app/android_backup_test.dart                    checks the two files above
tools/release/make-key.sh                                makes the key, once
tools/release/make_key_test.ts                           runs it with throwaway folders
deno.json                                                "test" also runs tools/release
docs/RILIS-ANDROID.md                                    the guide, in Indonesian
docs/SETUP-GOOGLE-SIGN-IN.md, CLAUDE.md, PLAN.md, spec   short additions
~/DanaSense-Kunci/release.jks, key.properties            made by the user; never in the repo
```

---

### Task 1: Sign a release only with the release key

**Files:**
- Modify: `app/android/app/build.gradle.kts`

**Interfaces:**
- Consumes: `key.properties` with `storeFile` (found next to it, so a copied folder works anywhere), `storePassword`, `keyAlias`, `keyPassword`.
- Produces: `flutter build apk --release` reads `~/DanaSense-Kunci/key.properties`. The Gradle property
  `releaseKeyProperties` names another file; only tests use it, with
  `--android-project-arg releaseKeyProperties=<path>`.

- [x] **Step 1: See the wrong behavior.** `flutter build apk --release --dart-define-from-file=env/dev.json` in `app/`.
  Expected: it succeeds, and `apksigner verify --print-certs` shows `45db5d25…71cd`, the debug key.
- [x] **Step 2: Change the build file.** Load the properties at the top. Create `signingConfigs["release"]` only when
  all four values are there, and give the `release` build type `signingConfigs.findByName("release")`; the two TODO
  lines about signing go. Stop early with a `doFirst` on the task `preReleaseBuild` that throws a `GradleException`:

  ```
  Kunci rilis tidak lengkap di <path> (kurang: <names>). Lihat docs/RILIS-ANDROID.md.
  ```

- [x] **Step 3: Check four builds.** The throwaway key is made in the scratchpad.

| Build | Expected |
| --- | --- |
| release, no key folder | fails within seconds with the message; no `app-release.apk` from this build |
| release, a file without `keyPassword` | fails; the message names only `keyPassword` |
| release, throwaway key | succeeds; `apksigner` shows the SHA-1 of the throwaway key |
| profile, no key folder | succeeds, as before |

### Task 2: Keep the app out of Android backups

**Files:**
- Modify: `app/android/app/src/main/AndroidManifest.xml`
- Create: `app/android/app/src/main/res/xml/data_extraction_rules.xml`
- Test: `app/test/app/android_backup_test.dart`

- [x] **Step 1: Write the failing test**, reading both files as text like `launcher_icon_test.dart`:

```dart
const modes = ['cloud-backup', 'device-transfer', 'cross-platform-transfer'];
const domains = [
  'root', 'file', 'database', 'sharedpref', 'external',
  'device_root', 'device_file', 'device_database', 'device_sharedpref',
];

test('Android backs nothing up', () {
  expect(manifest, contains('android:allowBackup="false"'));
  expect(manifest, contains('android:dataExtractionRules="@xml/data_extraction_rules"'));
});

test('no kind of transfer takes anything along', () {
  // A missing section means: copy everything.
  for (final mode in modes) {
    final section = RegExp('<$mode[^>]*>(.*?)</$mode>', dotAll: true).firstMatch(rules)![1]!;
    for (final domain in domains) {
      expect(section, contains('<exclude domain="$domain" path="." />'), reason: '$mode $domain');
    }
  }
  expect(rules, isNot(contains('<include')));
});
```

- [x] **Step 2: Run it.** `flutter test test/app/android_backup_test.dart`. Expected: FAIL.
- [x] **Step 3: Add the attributes and the rules file.** `cross-platform-transfer` has `platform="ios"`. One comment says
  why: the sign-in would travel along.
- [x] **Step 4: Run it again.** Expected: PASS. Whether Android obeys is checked in Task 3.

### Task 3: Try a release build on the emulator

The release key is not needed yet. A `key.properties` in the scratchpad points at the debug key, so the build installs
over the app that is there, and Google already knows it.

- [x] **Step 1: Before installing, measure the app that is there** (it still allows backup): the backup rows below must
  say `Success`, otherwise the check proves nothing. Also export the CSV and keep its SHA-256.
- [x] **Step 2: Build for arm64, install with `adb install -r`, and check:**

| Check | How | Expected |
| --- | --- | --- |
| still signed in | open the app | Beranda with the same totals |
| cloud backup | `bmgr backupnow com.danasense.app` with the local transport | not allowed |
| phone-to-phone | the same with Google's D2D transport and `backup_enable_d2d_test_mode 1` | not allowed, or no backup data |
| CSV | export to Downloads | the same SHA-256 as in step 1 |
| photo | Wi-Fi off, choose a photo in Scan | the "no internet" message: the photo was read and made smaller, nothing was sent |
| share menu | share a photo to "Scan di DanaSense", Wi-Fi off | the Scan screen opens |
| sign-in | "Keluar", then "Masuk dengan Google" | Beranda again |
| log | `logcat` of the app during all this | no email address, no `eyJ…` token, no transaction text |

- [x] **Step 3: If something breaks only in the release,** find the cause first (superpowers:systematic-debugging). A keep
  rule goes into `app/android/app/proguard-rules.pro` with one comment naming what needs it. `--no-shrink` is not a fix.
- [x] **Step 4: Put the emulator back:** the backup transport, `bmgr` state and test mode as they were, the local backup
  wiped, Wi-Fi on, the exported files deleted. Google's test script also uninstalls the app; that part is not run.

### Task 4: The key script and the guide

**Files:**
- Create: `tools/release/make-key.sh`, `tools/release/make_key_test.ts`, `docs/RILIS-ANDROID.md`
- Modify: `deno.json`, `docs/SETUP-GOOGLE-SIGN-IN.md`, `CLAUDE.md`, the spec §12

**Interfaces:**
- Produces: `bash tools/release/make-key.sh` creates `release.jks` and `key.properties` in `~/DanaSense-Kunci`, or in
  `$DANASENSE_KEY_DIR` (tests only), in the form Task 1 reads. Alias `danasense`.

- [x] **Step 1: Write the failing tests.** Each uses a fresh temporary folder and sends the password twice on stdin.
  `deno.json`: the `test` task gets `--allow-run=bash,keytool` and `tools/release`.

| Test | Expected |
| --- | --- |
| `makes a key that opens with the password` | exit 0; `keytool -list` with the values from `key.properties` shows alias `danasense`, valid for more than 25 years |
| `prints the SHA-1 and never the password` | stdout has the SHA-1 that `keytool` reports; the password is in neither stdout nor stderr |
| `only the owner can read it` | folder mode `700`, both files `600` |
| `refuses to replace a key` | second run: exit 1, `Kunci sudah ada di <folder>. Tidak ada yang diubah.`, both files unchanged; also when only one of the two is there |
| `the two passwords differ` | exit 1, `Kata sandi tidak sama. Tidak ada yang dibuat.`, no files |
| `a password that is too short or has other characters` | exit 1, `Pakai minimal 12 karakter: huruf, angka, - _ atau titik.`, no files; cases `pendek1`, `dua belas karakter`, `kata#sandi=panjang` |

- [x] **Step 2: Run `deno task test`.** Expected: the new tests FAIL, the 166 others pass.
- [x] **Step 3: Write the script.** `read -rs` for the password, `umask 077`, `keytool -genkeypair -storetype PKCS12
  -keyalg RSA -keysize 2048 -validity 10000 -dname "CN=DanaSense"`. The password goes to `keytool` through
  `-storepass:env`, not as an argument, where every program on the laptop could read it. A failed `keytool` leaves no
  half-made files. At the end it prints the SHA-1, the package name and "Salin folder ini ke tempat lain sekarang".
- [x] **Step 4: Run the tests again.** Expected: PASS.
- [x] **Step 5: Write `docs/RILIS-ANDROID.md`,** each command in its own block, with full paths:
  1. Sekali saja: membuat kunci, menyalin folder kunci, mendaftarkan SHA-1.
  2. Menyiapkan HP: Opsi pengembang, Debugging USB, dan yang khusus per merek:

     | Merek | Tambahan |
     | --- | --- |
     | Samsung | Matikan "Auto Blocker" selama memasang (Setelan, Keamanan dan privasi) |
     | Xiaomi, Redmi, POCO | Nyalakan "Instal via USB" di Opsi pengembang |

  3. Memasang: `flutter build apk --release --dart-define-from-file=env/dev.json`, lalu `adb install -r`.
  4. Memperbarui: naikkan `version:` di `pubspec.yaml` (`1.0.0+1` menjadi `1.0.1+2`), lalu langkah 3. Jangan
     `flutter install`.
  5. Kalau gagal: `unauthorized`, `INSTALL_FAILED_UPDATE_INCOMPATIBLE`, `INSTALL_FAILED_USER_RESTRICTED`,
     `INSTALL_FAILED_VERSION_DOWNGRADE`, `INSTALL_FAILED_INSUFFICIENT_STORAGE`, Google menolak login, "Konfigurasi
     belum lengkap". Untuk setiap pesan: penyebab dan langkahnya.
  6. Kunci hilang, HP baru, laptop baru: apa yang hilang (login), apa yang tidak (data di cloud), apa yang harus
     disalin (folder kunci dan `env/dev.json`).
  7. Setelah selesai: matikan Debugging USB, nyalakan lagi pengaman HP.
- [x] **Step 6: The other documents.** SETUP: the second Android client. CLAUDE.md: `tools/release/`, the key folder and
  the rule never to open it, and the release commands. Spec §12: the six choices.
- [x] **Step 7: All checks:** `flutter analyze`, `flutter test`, `deno task test`, `deno task check`, `deno fmt --check`
  on what Deno formats. `git status` shows no key, no `key.properties` and no APK. Report, and wait for the user.

### Task 5: The real key and Google Cloud (user at the laptop)

- [ ] **Step 1: The user runs `bash tools/release/make-key.sh`** in the Terminal panel and types a password of their own.
  Claude does not read the terminal while the password is typed.
- [ ] **Step 2: The user keeps the password** in their password manager.
- [ ] **Step 3: The user copies the folder** to a USB stick or another place that is not this laptop. Compare
  `shasum -a 256 release.jks` of both. Expected: equal.
- [ ] **Step 4: Build the release** and read the SHA-1 from the APK with `apksigner`. Expected: the SHA-1 the script
  printed, not `45:DB:…:71:CD`.
- [ ] **Step 5: The user adds an OAuth client** in Google Cloud, Google Auth Platform, Clients: type Android, name
  `DanaSense Android (rilis)`, package `com.danasense.app`, the SHA-1 of step 4. The debug client stays. Nothing changes
  in Supabase: the token is still made for the Web client.

### Task 6: Install on the phone (user at the laptop)

- [ ] **Step 1: The user prepares the phone** with section 2 of the guide and accepts "Izinkan debugging USB?".
  `adb devices` shows exactly one phone with state `device`.
- [ ] **Step 2: Look before installing:** Android version, processor, free space, and whether `com.danasense.app` is there.
  If it is there with another key, ask the user before removing it.
- [ ] **Step 3: `adb -s <phone> install -r app-release.apk`.** Expected: `Success`. The package on the phone is not
  debuggable and has the release SHA-1.
- [ ] **Step 4: The user tries it.** If Google refuses the sign-in, wait and try again before changing anything: a new
  client may need some time.

| The user tries | Expected |
| --- | --- |
| sign in with Google | Beranda with their own data |
| add a transaction, then delete it | the balance goes and comes back |
| scan a real receipt with the camera | the Periksa screen, every value can be changed |
| share a BCA proof from the gallery | "Scan di DanaSense" opens it |
| "Ekspor CSV", open the file in a spreadsheet app | columns apart; closes the open point of Part 2 |

- [ ] **Step 5: Fix what breaks,** cause first, with a test.
- [ ] **Step 6: Install the same APK once more** with `adb install -r`. Expected: `Success`, and still signed in.
- [ ] **Step 7: The user switches USB debugging off,** and Auto Blocker or "Instal via USB" back.
- [ ] **Step 8: `PLAN.md`:** tick the release, note the date and the phone's Android version, and the start of the two
  weeks of daily use that end Phase 6.

## Final checks

- [ ] All suites of Task 4 step 7 again, if anything changed since.
- [ ] `git log -p` and `git status`: no key, no password, no `key.properties`.
- [ ] Read the change once more against this plan and spec §5 and §12.
- [ ] Report the rulings made, and what was not tested.
