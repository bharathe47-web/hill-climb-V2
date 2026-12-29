# Phase 1 Report (Steps 5–9) — Android Identity, Gradle Template, Keystore & First Signed AAB

- **Repository:** `/home/daniel/hill-climb-V2`
- **Branch / base commit:** `reClean` (`bd71689`)
- **Engine:** Godot Engine `4.8.stable.arch_linux.6b1d9928d`
- **Date:** 2026-12-23
- **Status:** Steps 5–9 **COMPLETE** — **STOPPED at Step 10** pending human confirmation (no Play Console upload performed).

---

## Step 5 — Application Identity in `project.godot`

Confirmed directly from the installed `/usr/bin/godot` (4.8.stable) binary:
- `project.godot` `[application]` supports `application/config/version` (`config/version`), **not** `package/unique_name`, `version/name`, or `version/code`.
- `package/unique_name`, `version/name`, and `version/code` are **Android export preset options** stored in `export_presets.cfg` `[preset.0.options]`.

Changes made to `project.godot` (with `config/name="Hill Climb"` left untouched):

```diff
 config/name="Hill Climb"
 run/main_scene="res://scenes/main/Main.tscn"
-config/features=PackedStringArray("4.7", "Mobile")
+config/features=PackedStringArray("4.8", "Mobile")
+config/version="1.0"
 config/icon="res://icon.svg"
```

---

## Step 6 — Android Gradle Build Template (`res://android/`)

- Verified `res://android/` did **not** exist prior to installation (zero conflicts with existing project files).
- Installed via Godot 4.8 CLI:
  ```bash
  godot --headless --path /home/daniel/hill-climb-V2 \
    --install-android-build-template \
    --export-release "Android" build/android/wildroute.aab
  ```
- Created:
  - `res://android/.build_version` → `4.8.stable`
  - `res://android/build/` containing: `.gdignore`, `assetPackInstallTime/`, `build/`, `build.gradle`, `config.gradle`, `dataLib/`, `fusedDepsLib/`, `.gradle/`, `gradle/`, `gradle.properties`, `gradlew`, `gradlew.bat`, `libs/`, `proguard-rules.pro`, `settings.gradle`, `src/`
- Confirmed `/android/` is ignored by `.gitignore:3` and untracked by git.

---

## Step 7 — Android Export Preset (`export_presets.cfg`)

Created `/home/daniel/hill-climb-V2/export_presets.cfg` with AAB as primary output (`gradle_build/use_gradle_build=true`, `gradle_build/export_format=1`), leaving architecture, texture-format, and permission settings at Godot 4.8 defaults:

```ini
[preset.0]

name="Android"
platform="Android"
runnable=true
advanced_options=false
dedicated_server=false
custom_features=""
export_filter="all_resources"
include_filter=""
exclude_filter=""
export_path="build/android/wildroute.aab"
patches=PackedStringArray()
encryption_include_filters=""
encryption_exclude_filters=""
seed=0
encrypt_pck=false
encrypt_directory=false
script_export_mode=2

[preset.0.options]

gradle_build/use_gradle_build=true
gradle_build/export_format=1
package/unique_name="com.daniel.wildroute"
version/code=1
version/name="1.0"
```

### Secrets / Git Safety Check
- **Keystore path & password embedded in `export_presets.cfg`:** **None.** Release signing was passed solely via Godot 4.8's native environment variables (`GODOT_ANDROID_KEYSTORE_RELEASE_PATH`, `GODOT_ANDROID_KEYSTORE_RELEASE_USER`, `GODOT_ANDROID_KEYSTORE_RELEASE_PASSWORD`).
- **`.godot/export_credentials.cfg`:** Confirmed **does not exist**.
- **`.gitignore` status:** `export_presets.cfg` is already listed at `.gitignore:7` (so it is currently ignored and untracked). Since it contains no secrets, it can safely remain ignored or be tracked later if desired for CI/team sharing.

---

## Step 8 — Release Keystore Generation

- **Location (outside repo):** `/home/daniel/keystores/wildroute-release.jks` (`chmod 600`; parent dir `chmod 700`)
- **Password file (for user backup only; never printed/logged):** `/home/daniel/keystores/wildroute-release.pass` (`chmod 600`) — **move this password into a password manager and delete the `.pass` file once backed up.**
- **Store type / algorithm:** `PKCS12`, `RSA` 2048-bit (`SHA256withRSA`)
- **Alias:** `wildroute`
- **Owner / DN:** `CN=WildRoute`
- **Validity:** `10,000` days (`2026-12-23` → `2054-05-10`)
- **Certificate SHA-256 fingerprint:** `58:AB:83:E7:73:96:6D:CA:E9:02:B5:9C:B6:ED:9C:52:51:E9:75:4E:65:C3:30:08:96:F1:61:D6:0D:6F:8B:DF`
- **Defensive `.gitignore` update:** Added `*.jks` and `*.keystore` to `.gitignore` (`git check-ignore -v` verified both rules active).
- **Git tracking check:** Confirmed no `.jks`, `.keystore`, `export_presets.cfg`, `export_credentials.cfg`, `android/`, or `.aab` files are tracked by git.

---

## Step 9 — First Signed Release AAB Export & Sanity Checks

- **Output file:** `/home/daniel/hill-climb-V2/build/android/wildroute.aab`
- **Export command exit code:** `0` (`Build complete.` in 10m 8s including first-time Gradle/AGP/dependency download)
- **File size:** `286,840,908` bytes (**`274 MiB`** compressed; `320.01 MiB` uncompressed across `4,488` zip entries)
- **ZIP integrity (`unzip -tq`):** `No errors detected in compressed data`
- **Signature verification (`jarsigner -verify`):** **`jar verified.`**
  - Expected self-signed / no-TSA / JDK `JarInputStream` info warnings only.
  - `keytool -printcert -jarfile`: matches release keystore (`CN=WildRoute`, valid `2026-12-23` to `2054-05-10`, SHA-256 `58:AB:83:E7:73:96:6D:CA:E9:02:B5:9C:B6:ED:9C:52:51:E9:75:4E:65:C3:30:08:96:F1:61:D6:0D:6F:8B:DF`).
  - `META-INF/` entries present: `MANIFEST.MF`, `WILDROUT.SF`, `WILDROUT.RSA`.
- **`bundletool` availability:** Not installed on this machine; structural checks were performed with `unzip -tq`, Python `zipfile`, `jarsigner`, and `keytool`.
- **Bundle contents summary:**
  - `BundleConfig.pb`: present
  - `base/manifest/AndroidManifest.xml`: present (contains `com.daniel.wildroute` and `1.0`)
  - `base/resources.pb`: present (contains `Hill Climb` display name)
  - Native ABIs (`base/lib/`): `arm64-v8a` only (Godot 4.8 default — `22.80 MiB` compressed / `63.46 MiB` raw)
  - `base/dex`: `1.70 MiB` compressed
  - `base/res`: `0.18 MiB` compressed (`70` files)
  - `assetPackInstallTime/assets`: **`247.14 MiB` compressed** (`4,364` files):
    - `.godot/`: `236.52 MiB` (`1,932` files — imported textures/audio/scenes)
    - `assets/`: `8.36 MiB` (`1,825` files)
    - `scripts/`: `1.44 MiB` (`285` files)
    - `tests/`: `0.64 MiB` (`207` files)
    - `assets.sparsepck`: `0.17 MiB`
    - `scenes/`: `0.01 MiB` (`102` files)

### Non-Blocking Findings Noted During Export (Not Modified)
1. **`tests/` is included in the AAB (`0.64 MiB`, `207` files)** because `exclude_filter` is currently empty. During export, `res://tests/test_save_node.gd` logged a parse error (`Identifier "GameState" not declared in the current scope` / `"SaveSystem"`). Recommend adding `tests/*` to `exclude_filter` before production submission.
2. **Godot headless CLI messages (harmless):** `WARNING: Scan thread aborted...`, `ERROR: EditorSettings not instantiated yet when getting setting "export/android/shutdown_adb_on_exit".`, and `WARNING: 1 ObjectDB instance was leaked at exit`.
3. **Architecture default:** Only `arm64-v8a` was bundled by Godot 4.8 defaults (covers all modern 64-bit Android devices; revisit only if legacy 32-bit `armeabi-v7a` support is needed).
4. **Bundle size context:** `assetPackInstallTime/assets/.godot` accounts for `236.52 MiB` of the `274 MiB` AAB — confirming the value of Play Asset Delivery (on-demand packs for optional Indian Roadways maps) in the next phase.

---

## Step 10 — PAUSED for Human Confirmation

No upload to Google Play Console has been performed. Before proceeding, please confirm:

1. **(a)** Should `build/android/wildroute.aab` be uploaded to Google Play Console as an **internal testing** release?
2. **(b)** Have you securely backed up **both** `/home/daniel/keystores/wildroute-release.jks` and the password from `/home/daniel/keystores/wildroute-release.pass` outside this machine (e.g., in a password manager)? Losing either permanently prevents updating `com.daniel.wildroute` on Google Play (once backed up, delete the plaintext `.pass` file).
