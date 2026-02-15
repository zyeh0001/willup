# Release Hardening Report (Flutter)

**Date:** 2026-02-10
**Scope:** Android
**Flavor:** None (single variant)

## Summary

**Ship recommendation:** ⚠️ **Ship with risks**

Before shipping to Google Play, you MUST address the P0 items. The P1 items should be addressed to avoid future Play Store issues.

### Top risks (max 5):
1. **P0 - Debug signing config in release** - Uses debug keys, will be rejected by Google Play
2. **P0 - Package ID is placeholder** - `com.example.willup` must be changed to unique ID
3. **P1 - Large AAB size (118MB)** - 49MB of audio assets; may impact downloads
4. **P1 - No adaptive icons** - Android 8+ devices show legacy icons in circles
5. **P2 - 16 files need formatting** - Minor code style inconsistencies

## Build Evidence

- **Flutter version:** 3.35.5 (stable)
- **Dart SDK:** 3.9.2
- **Doctor highlights:**
  - ✓ Android toolchain (SDK 36.1.0)
  - ✓ Android Studio 2025.1
  - ✗ Xcode incomplete (not relevant for Android release)
- **Release artifact:**
  - AAB path: `build/app/outputs/bundle/release/app-release.aab`
  - Size: **118 MB** (large - primarily audio assets)

## Pass/Fail Table

| Category | Check | Result | Evidence | Fix |
|---|---|---:|---|---|
| Build | Release AAB builds | ✅ PASS | Built successfully in 117.4s | - |
| Build | versionCode/versionName set | ✅ PASS | `1.0.0+1` in pubspec.yaml | Bump before each release |
| Build | Signing config for release | ❌ FAIL | `signingConfig = signingConfigs.getByName("debug")` | Create upload keystore |
| Build | Package ID unique | ❌ FAIL | `com.example.willup` | Change to your domain |
| Security | No secrets in repo | ✅ PASS | `.env` empty, gitignored | - |
| Security | No keystores committed | ✅ PASS | No `.jks`/`.keystore` files found | - |
| Security | Cleartext traffic | ✅ PASS | Not enabled | - |
| Privacy | No PII in logs | ✅ PASS | All debugPrint gated by kDebugMode | - |
| Privacy | Debug banner disabled | ✅ PASS | `debugShowCheckedModeBanner: false` | - |
| Android | Permissions minimal | ⚠️ REVIEW | 16 permissions (some sensitive) | Justify in Play Console |
| Android | Proguard configured | ✅ PASS | minify+shrink enabled, rules present | - |
| Android | Adaptive icons | ❌ FAIL | Only legacy `ic_launcher.png` present | Add foreground/background |
| Perf | Timer cleanup | ✅ PASS | Timers cancelled in dispose() | - |
| Perf | Asset size | ⚠️ WARN | 49MB audio in white_noise folder | Compress or stream |
| Static | flutter analyze | ✅ PASS | No issues found | - |
| Static | Code formatting | ⚠️ WARN | 16 files would be reformatted | Run `dart format .` |

## Findings (details)

### P0 (must fix before Play Store submission)

- [ ] **Debug signing config used in release build**
  - Evidence: `android/app/build.gradle.kts:46`
    ```kotlin
    signingConfig = signingConfigs.getByName("debug")
    ```
  - Fix:
    1. Create an upload keystore: `keytool -genkey -v -keystore upload-keystore.jks -keyalg RSA -keysize 2048 -validity 10000 -alias upload`
    2. Store keystore OUTSIDE repo (never commit)
    3. Create `android/key.properties` (gitignored):
       ```properties
       storePassword=<password>
       keyPassword=<password>
       keyAlias=upload
       storeFile=<path-to-keystore>
       ```
    4. Update `build.gradle.kts` to load signing config from key.properties

- [ ] **Package ID is placeholder**
  - Evidence: `android/app/build.gradle.kts:25`
    ```kotlin
    applicationId = "com.example.willup"
    ```
  - Fix: Change to unique reverse-domain ID like `com.yourcompany.willup`
  - Note: Also update namespace at line 9

### P1 (should fix)

- [ ] **Large AAB size (118MB)**
  - Evidence:
    ```
    assets/audio/white_noise/meditation.mp3 - 19MB
    assets/audio/white_noise/zen-wind.mp3 - 19MB
    assets/audio/white_noise/ total - 49MB
    ```
  - Fix options:
    1. Compress audio files (convert to OGG, lower bitrate)
    2. Use Android App Bundle asset delivery for on-demand download
    3. Stream audio from CDN instead of bundling

- [ ] **No adaptive icons (Android 8+ requirement)**
  - Evidence: `android/app/src/main/res/mipmap-anydpi-v26/` is empty
  - Fix:
    1. Create `ic_launcher_foreground.png` and `ic_launcher_background.png`
    2. Add `ic_launcher.xml` in mipmap-anydpi-v26:
       ```xml
       <adaptive-icon xmlns:android="http://schemas.android.com/apk/res/android">
         <background android:drawable="@mipmap/ic_launcher_background"/>
         <foreground android:drawable="@mipmap/ic_launcher_foreground"/>
       </adaptive-icon>
       ```
    3. Or use flutter_launcher_icons to generate automatically

- [ ] **Many sensitive permissions require justification**
  - Evidence: `android/app/src/main/AndroidManifest.xml`
    - `SYSTEM_ALERT_WINDOW` - Draw over apps
    - `PACKAGE_USAGE_STATS` - Protected permission
    - `BIND_ACCESSIBILITY_SERVICE` - For app blocker
    - `BIND_NOTIFICATION_LISTENER_SERVICE` - Media control
    - `DISABLE_KEYGUARD` - Alarm screen
  - Fix: Prepare justification for Play Console review (these are legitimate for alarm/focus app features)

- [ ] **Outdated dependencies (14 major updates available)**
  - Evidence: `flutter pub outdated` shows:
    - flutter_local_notifications 19.5.0 → 20.0.0
    - go_router 16.3.0 → 17.1.0
    - permission_handler 11.4.0 → 12.0.1
    - And 11 more...
  - Fix: Run `flutter pub upgrade --major-versions` and test thoroughly

### P2 (nice to have)

- [ ] **16 files need formatting**
  - Evidence: `dart format --set-exit-if-changed .` found 16 changed files
  - Fix: Run `dart format .` to auto-format

- [ ] **.DS_Store files in assets**
  - Evidence:
    ```
    assets/.DS_Store (6KB)
    assets/audio/.DS_Store (6KB)
    ```
  - Fix: Delete and add to `.gitignore`:
    ```
    **/.DS_Store
    ```

- [ ] **Discontinued dependencies**
  - Evidence: `flutter pub outdated` warns:
    - `js` - discontinued
    - `build_resolvers` - discontinued
    - `build_runner_core` - discontinued
  - Fix: These are transitive deps; update parent packages to resolve

## Commands run + outputs

```text
$ flutter --version
Flutter 3.35.5 • channel stable

$ flutter doctor -v
[✓] Flutter, Android toolchain, Chrome, Android Studio, VS Code
[!] Xcode incomplete (not needed for Android)

$ flutter analyze
No issues found!

$ dart format --set-exit-if-changed .
Formatted 187 files (16 changed)

$ flutter pub outdated
14 direct dependencies have major updates available
3 packages discontinued

$ flutter build appbundle --release
✓ Built build/app/outputs/bundle/release/app-release.aab (123.5MB)
Font tree-shaking: CupertinoIcons 99.7%, MaterialIcons 99.4%
```

## Release Gate Checklist

| Gate | Status | Blocker? |
|------|--------|----------|
| Release builds successfully | ✅ | No |
| No secrets in codebase | ✅ | No |
| Production signing configured | ❌ | **YES** |
| Unique application ID | ❌ | **YES** |
| flutter analyze clean | ✅ | No |
| Permissions documented | ⚠️ | Prepare for review |
| App size acceptable | ⚠️ | May impact downloads |

## Next Steps

1. **Immediate (before Play Store upload):**
   - Create upload keystore and configure release signing
   - Change applicationId from `com.example.willup`
   - Test signed release on device

2. **Before first release:**
   - Prepare permission justifications for Play Console
   - Consider reducing audio asset size
   - Add adaptive icons

3. **Recommended:**
   - Run `dart format .`
   - Update major dependencies
   - Delete .DS_Store files
