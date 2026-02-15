# WillUp Release Plan

A step-by-step guide to prepare WillUp for Google Play submission.

---

## Phase 1: Blockers (Must Complete)

### Step 1: Change Application ID

**Status:** ⬜ Not started

The current `com.example.willup` will be rejected by Google Play.

**Files to update:**
- `android/app/build.gradle.kts` - lines 9 and 25

**Action:**
```kotlin
// Change from:
namespace = "com.example.willup"
applicationId = "com.example.willup"

// Change to (use your domain):
namespace = "com.willupapp.willup"
applicationId = "com.willupapp.willup"
```

**Also update Kotlin package declarations in:**
- `android/app/src/main/kotlin/com/example/willup/` → rename folder structure
- All `.kt` files: update `package com.example.willup` to new package

---

### Step 2: Create Upload Keystore

**Status:** ⬜ Not started

Google Play requires a signed release build. Never commit the keystore to git.

**Action:**
```bash
# Generate keystore (run in terminal, NOT in project folder)
keytool -genkey -v \
  -keystore ~/willup-upload-key.jks \
  -keyalg RSA \
  -keysize 2048 \
  -validity 10000 \
  -alias upload

# You'll be prompted for:
# - Keystore password (save this securely!)
# - Key password (can be same as keystore)
# - Name, Organization, etc.
```

**IMPORTANT:** Store the keystore and passwords in a secure location (password manager, secure notes). If you lose these, you cannot update your app on Play Store.

---

### Step 3: Configure Release Signing

**Status:** ⬜ Not started

**Create `android/key.properties`:**
```properties
storePassword=YOUR_KEYSTORE_PASSWORD
keyPassword=YOUR_KEY_PASSWORD
keyAlias=upload
storeFile=/Users/charles.yeh/willup-upload-key.jks
```

**Add to `.gitignore`:**
```
android/key.properties
*.jks
*.keystore
```

**Update `android/app/build.gradle.kts`:**
```kotlin
import java.util.Properties
import java.io.FileInputStream

plugins {
    id("com.android.application")
    id("kotlin-android")
    id("dev.flutter.flutter-gradle-plugin")
}

// Load key.properties
val keystorePropertiesFile = rootProject.file("key.properties")
val keystoreProperties = Properties()
if (keystorePropertiesFile.exists()) {
    keystoreProperties.load(FileInputStream(keystorePropertiesFile))
}

android {
    namespace = "com.willupapp.willup"  // Your new namespace
    compileSdk = flutter.compileSdkVersion
    ndkVersion = flutter.ndkVersion

    // ... existing compileOptions and kotlinOptions ...

    signingConfigs {
        create("release") {
            keyAlias = keystoreProperties["keyAlias"] as String
            keyPassword = keystoreProperties["keyPassword"] as String
            storeFile = file(keystoreProperties["storeFile"] as String)
            storePassword = keystoreProperties["storePassword"] as String
        }
    }

    defaultConfig {
        applicationId = "com.willupapp.willup"  // Your new ID
        minSdk = 24
        targetSdk = flutter.targetSdkVersion
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }

    buildTypes {
        release {
            isMinifyEnabled = true
            isShrinkResources = true
            proguardFiles(
                getDefaultProguardFile("proguard-android-optimize.txt"),
                "proguard-rules.pro"
            )
            signingConfig = signingConfigs.getByName("release")
        }
    }
}
```

---

### Step 4: Test Signed Release Build

**Status:** ⬜ Not started

```bash
# Clean and rebuild
flutter clean
flutter pub get

# Build signed AAB
flutter build appbundle --release

# Install on device to test
flutter build apk --release
adb install build/app/outputs/flutter-apk/app-release.apk
```

**Verify:**
- [ ] App installs without error
- [ ] App launches and functions correctly
- [ ] Alarms work
- [ ] Modes work
- [ ] All permissions request properly

---

## Phase 2: Important Improvements

### Step 5: Add Adaptive Icons

**Status:** ⬜ Not started

Modern Android devices (8+) use adaptive icons. Without them, your icon appears in a white circle.

**Option A - Use flutter_launcher_icons (Recommended):**

Update `pubspec.yaml`:
```yaml
dev_dependencies:
  flutter_launcher_icons: ^0.14.2

flutter_launcher_icons:
  android: true
  ios: false
  image_path: "assets/branding/app-icon.png"
  adaptive_icon_background: "#1A1A2E"  # Your app's dark background
  adaptive_icon_foreground: "assets/branding/app-icon-foreground.png"
```

Then run:
```bash
dart run flutter_launcher_icons
```

**Note:** You'll need to create `app-icon-foreground.png` (icon on transparent background, centered with padding for safe zone).

---

### Step 6: Reduce App Size (Optional but Recommended)

**Status:** ⬜ Not started

Current AAB is 118MB. The white noise files are 49MB.

**Options:**

1. **Compress audio files:**
   ```bash
   # Convert to OGG at lower bitrate (requires ffmpeg)
   for f in assets/audio/white_noise/*.mp3; do
     ffmpeg -i "$f" -c:a libvorbis -q:a 4 "${f%.mp3}.ogg"
   done
   ```

2. **Use Play Asset Delivery** for on-demand download

3. **Stream from CDN** instead of bundling

---

### Step 7: Bump Version for Release

**Status:** ⬜ Not started

Update `pubspec.yaml`:
```yaml
version: 1.0.0+1  # Change to 1.0.0+1 for first release
```

Format: `major.minor.patch+buildNumber`
- Increment `buildNumber` for every Play Store upload
- Increment version numbers based on changes

---

## Phase 3: Code Cleanup

### Step 8: Format Code

**Status:** ⬜ Not started

```bash
dart format .
```

---

### Step 9: Clean Up Assets

**Status:** ⬜ Not started

```bash
# Remove .DS_Store files
find . -name ".DS_Store" -delete

# Add to .gitignore
echo "**/.DS_Store" >> .gitignore
```

---

## Phase 4: Play Store Preparation

### Step 10: Prepare Play Console Content

**Status:** ⬜ Not started

You'll need:
- [ ] App title (30 chars max)
- [ ] Short description (80 chars max)
- [ ] Full description (4000 chars max)
- [ ] App icon (512x512 PNG)
- [ ] Feature graphic (1024x500 PNG)
- [ ] Screenshots (phone, 7" tablet, 10" tablet)
- [ ] Privacy policy URL
- [ ] App category (Productivity or Lifestyle)

---

### Step 11: Prepare Permission Justifications

**Status:** ⬜ Not started

Google will ask why you need these permissions:

| Permission | Justification |
|------------|---------------|
| `SYSTEM_ALERT_WINDOW` | Display alarm screen over lock screen and other apps |
| `SCHEDULE_EXACT_ALARM` | Schedule alarms at precise times |
| `USE_FULL_SCREEN_INTENT` | Show full-screen alarm when device is locked |
| `FOREGROUND_SERVICE_*` | Play alarm sounds and white noise in background |
| `BIND_ACCESSIBILITY_SERVICE` | App blocker feature during Focus/Sleep modes |
| `BIND_NOTIFICATION_LISTENER` | Pause external media when mode starts |
| `PACKAGE_USAGE_STATS` | Detect when blocked apps are opened |
| `ACCESS_NOTIFICATION_POLICY` | Enable Do Not Disturb during modes |

---

### Step 12: Upload to Play Console

**Status:** ⬜ Not started

1. Go to [Google Play Console](https://play.google.com/console)
2. Create new app
3. Complete store listing
4. Upload AAB (`build/app/outputs/bundle/release/app-release.aab`)
5. Complete content rating questionnaire
6. Set pricing (Free)
7. Select countries
8. Submit for review

---

## Quick Reference Commands

```bash
# Full release build sequence
flutter clean
flutter pub get
flutter build appbundle --release

# Test on device
flutter build apk --release
adb install build/app/outputs/flutter-apk/app-release.apk

# Check AAB size
ls -lh build/app/outputs/bundle/release/app-release.aab
```

---

## Checklist Summary

### Must Complete (Blockers)
- [ ] Step 1: Change Application ID
- [ ] Step 2: Create Upload Keystore
- [ ] Step 3: Configure Release Signing
- [ ] Step 4: Test Signed Release Build

### Should Complete
- [ ] Step 5: Add Adaptive Icons
- [ ] Step 6: Reduce App Size
- [ ] Step 7: Bump Version

### Nice to Have
- [ ] Step 8: Format Code
- [ ] Step 9: Clean Up Assets

### Play Store
- [ ] Step 10: Prepare Content
- [ ] Step 11: Prepare Permission Justifications
- [ ] Step 12: Upload to Play Console
