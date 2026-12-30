# Android Release AAB Report — HC-001

- **Project:** Hill Climb V2 (`/home/daniel/hill-climb-V2`)
- **Branch / Commit:** `perf/mobile-optimization` (`182e9af2`, clean working tree prior to writing this report)
- **Engine:** Godot `4.8.stable.arch_linux.6b1d9928d` (`library.version`: `4.8.0.stable`)
- **Build Date:** 2026-12-30
- **Overall Result:** Release-signed AAB generated and validated locally. *(Local validation does **not** guarantee Google Play Console acceptance.)*

---

## 1. Check Status Summary

| # | Check | Result | Evidence |
|---:|---|---|---|
| 1 | Preset 0 configured for AAB + Gradle | **PASS** | `gradle_build/use_gradle_build=true`, `gradle_build/export_format=1` |
| 2 | Debug disabled in release export | **PASS** | `--export-release` used; `android:debuggable` absent from manifest; `PerfOverlay` auto-disabled when `not OS.is_debug_build()` |
| 3 | Release AAB exists at target path | **PASS** | `build/releases/hill-climb-v2-release.aab` (`195,633,524` bytes / `186.57 MiB`) |
| 4 | Existing debug APK preserved untouched | **PASS** | `build/android/wildroute-debug.apk` (`301,201,618` bytes, timestamp `Dec 29 17:58`) |
| 5 | `bundletool 1.18.3 validate` | **PASS** | Exit code `0` (`bundletool-all.jar` v1.18.3) |
| 6 | Application ID matches `com.inkyank.wildroute` | **PASS** | Manifest `package="com.inkyank.wildroute"`, file provider `com.inkyank.wildroute.fileprovider` |
| 7 | Version code & version name | **PASS** | `android:versionCode="1"`, `android:versionName="1.0"` |
| 8 | Minimum / compile / target SDK | **PASS** | `minSdkVersion="24"`, `compileSdkVersion="36"`, `targetSdkVersion="36"` |
| 9 | Native architectures (`arm64-v8a` + `armeabi-v7a`) | **PASS** | Both ABIs present with `libgodot_android.so` and `libc++_shared.so`; `PAGE_ALIGNMENT_16K` configured |
| 10 | Excluded directories (`tests/`, `tools/`, `docs/`, `videos/`) | **PASS** | `0` hits for all four directories |
| 11 | ZIP integrity (`unzip -tq`) | **PASS** | `No errors detected in compressed data` |
| 12 | `jarsigner -verify` signature check | **PASS** | `jar verified.` (expected self-signed / no-TSA / JDK `JarInputStream` info warnings only) |
| 13 | AAB signing certificate fingerprint extracted | **PASS** | Alias `mykey`, SHA-256 `E5:79:54:EE:16:3E:04:07:DC:34:15:F0:FF:43:5F:99:E8:52:FC:80:D0:AA:00:60:77:30:C4:0B:36:C2:04:EA` |
| 14 | Direct comparison against `/home/daniel/keys/hill-climb-upload.jks` | **NOT RUN** | Requires owner keystore password; owner should verify the SHA-256 above matches `keytool -list` output |
| 15 | Export log error check (`build/releases/export_aab.log`) | **PASS** | Zero script/Gradle errors; only 1 harmless headless-exit message (`export/android/shutdown_adb_on_exit`) |
| 16 | No signing credentials tracked in Git | **PASS** | No `.jks`, `.keystore`, `.pass`, `.godot/export_credentials.cfg`, or passwords in repo |
| 17 | Real-device install / Google Play Console upload | **NOT RUN** | Manual owner action required |

---

## 2. Export Preset Configuration (Preset 0: `"Android"`)

File: `export_presets.cfg` (gitignored, zero secrets embedded)

- `platform`: `"Android"`
- `gradle_build/use_gradle_build`: `true`
- `gradle_build/export_format`: `1` (AAB)
- `package/unique_name`: `"com.inkyank.wildroute"`
- `version/name`: `"1.0"`
- `version/code`: `1`
- `architectures/arm64-v8a`: `true`
- `architectures/armeabi-v7a`: `true`
- `exclude_filter`: `"tests/*, tools/*, docs/*, videos/*"`
- Signing input: environment variables (`GODOT_ANDROID_KEYSTORE_RELEASE_PATH`, `GODOT_ANDROID_KEYSTORE_RELEASE_USER`, `GODOT_ANDROID_KEYSTORE_RELEASE_PASSWORD`) supplied locally via `build/releases/run_release_export.fish` (gitignored).

---

## 3. Release Artifact Details

- **Path:** `/home/daniel/hill-climb-V2/build/releases/hill-climb-v2-release.aab`
- **Exact size:** `195,633,524` bytes (`186.57 MiB` / `187M`)
- **Uncompressed size:** `651,230,361` bytes (`621.06 MiB` across `4,334` zip entries)
- **Compressed total inside archive:** `194,397,074` bytes (`185.39 MiB`)
- **SHA-256 checksum:**
  ```text
  957d51eb7ff3a27a031411148106ed73cfa32690f9daf365f4a9f08e999acec9
  ```
- **App label (`base/resources.pb`):** `Hill Climb` (present)
- **Renderer metadata:** `org.godotengine.rendering.method = gl_compatibility`
- **Native page alignment (`bundletool dump config`):** `PAGE_ALIGNMENT_16K`

### Archive Breakdown (Compressed Size)

| Bucket | Files | Compressed Size |
|---|---:|---:|
| `assetPackInstallTime/assets` | 4,208 | 135.87 MiB |
| `base/lib` | 4 | 47.11 MiB |
| `base/dex` | 1 | 1.70 MiB |
| `META-INF/MYKEY.SF` | 1 | 0.25 MiB |
| `META-INF/MANIFEST.MF` | 1 | 0.24 MiB |
| `base/res` | 70 | 0.18 MiB |
| `base/root` | 37 | 0.01 MiB |
| `base/resources.pb` | 1 | 0.01 MiB |

### Native Libraries

- `base/lib/arm64-v8a/libgodot_android.so` (`65,168,288` B)
- `base/lib/arm64-v8a/libc++_shared.so` (`1,374,336` B)
- `base/lib/armeabi-v7a/libgodot_android.so` (`67,388,228` B)
- `base/lib/armeabi-v7a/libc++_shared.so` (`963,028` B)

*(Note: Previous Dec 23 pre-optimization AAB was `286,840,908` bytes / `274 MiB` with `arm64-v8a` only. This build is **−91.21 MiB (−31.8%) smaller** even while shipping both `arm64-v8a` and `armeabi-v7a`.)*

---

## 4. Signing Status

- **Keystore reused:** `/home/daniel/keys/hill-climb-upload.jks` (`2,742` bytes; no new keystore generated)
- **Signing alias:** `mykey` (`META-INF/MYKEY.SF`, `META-INF/MYKEY.RSA`, `META-INF/MANIFEST.MF`)
- **Certificate Owner / Issuer:** `CN=HillClimbV2, OU=Dev, O=HillClimbV2, L=Theni, ST=Tamilnadu, C=IN`
- **Signature Algorithm:** `SHA256withRSA`
- **Validity:** `Mon Dec 28 14:01:41 IST 2026` until `Fri May 15 14:01:41 IST 2054` (well past Google Play's Oct 22, 2033 minimum)
- **SHA-1 Fingerprint:** `45:88:6D:D7:77:92:2B:72:ED:5E:84:B6:6F:EA:88:84:C1:17:04:87`
- **SHA-256 Fingerprint:** `E5:79:54:EE:16:3E:04:07:DC:34:15:F0:FF:43:5F:99:E8:52:FC:80:D0:AA:00:60:77:30:C4:0B:36:C2:04:EA`
- **Passwords printed/stored in repo:** None.

---

## 5. Build Warnings & Errors (`build/releases/export_aab.log`)

- **Build / Gradle / GDScript errors:** None (`[  99% ] export | Build complete.`, exit code `0`).
- **Single log entry (harmless headless-exit message):**
  ```text
  ERROR: EditorSettings not instantiated yet when getting setting "export/android/shutdown_adb_on_exit".
     at: _EDITOR_GET (editor/settings/editor_settings.cpp:1723)
  ```
- **`jarsigner -verify` warnings (expected for Android upload keys):** self-signed certificate, no timestamp authority, POSIX file permission attributes ignored, and JDK `JarFile`/`JarInputStream` info note.

---

## 6. SDK & Toolchain Configuration

- Android Gradle template: `4.8.stable` (`res://android/.build_version`)
- AGP: `8.13.2` · Gradle wrapper: `8.14.5` · JDK: OpenJDK `17`
- Android SDK: `compileSdk=36`, `targetSdk=36`, `minSdk=24`, `buildTools='36.1.0'`
- Validation tool: `bundletool 1.18.3` (`/home/daniel/.local/share/bundletool/bundletool-all.jar`)

---

## 7. Remaining Manual Owner Actions

1. **Verify keystore fingerprint match locally:** Run `keytool -list -keystore /home/daniel/keys/hill-climb-upload.jks` and confirm the SHA-256 matches `E5:79:54:EE:16:3E:04:07:DC:34:15:F0:FF:43:5F:99:E8:52:FC:80:D0:AA:00:60:77:30:C4:0B:36:C2:04:EA`.
2. **Back up the upload keystore** (`/home/daniel/keys/hill-climb-upload.jks`, alias `mykey`, and password) securely outside this machine, and remove the duplicate copy in `/home/daniel/Pictures/hill-climb-upload.jks`.
3. **Upload to Google Play Console Internal Testing** as the first upload for **`com.inkyank.wildroute`** (accept Play App Signing; note this locks `com.inkyank.wildroute` permanently).
4. **Test the Play-installed build on real Android devices** (32-bit and/or 64-bit) for gameplay, controls, audio, haptics, `gl_compatibility` shaders, VRAM-compressed visuals, and frame rate.
5. **Complete Play Console requirements before public release** (privacy policy, Data Safety, content rating/IARC, ads declaration, store graphics).
6. **Decide whether to commit this report** (`docs/android_release_aab_report.md`) and whether/when to merge `perf/mobile-optimization` into `main`. *(Nothing was pushed or merged in this task.)*
