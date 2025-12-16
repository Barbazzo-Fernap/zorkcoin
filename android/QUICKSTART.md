# Quick Start Guide

This is a quick reference for getting started with the Zorkcoin Android port.

## Prerequisites Checklist

- [ ] Android Studio installed
- [ ] Android NDK r26+ installed (via SDK Manager)
- [ ] Android SDK Platform 24+ installed
- [ ] CMake 3.22.1+ installed (via SDK Manager)
- [ ] Git repository cloned and on `android-port` branch

## Quick Build (Development)

### Step 1: Open Project

```bash
cd /path/to/zorkcoin/android
```

Open the `android/` directory in Android Studio.

### Step 2: Let Gradle Sync

Android Studio will automatically sync Gradle dependencies. Wait for this to complete.

### Step 3: Build APK

**In Android Studio:**
- Build → Make Project (Ctrl+F9 / Cmd+F9)

**Or via command line:**
```bash
./gradlew assembleDebug
```

### Step 4: Install and Run

**On Emulator:**
1. Start Android Emulator from Android Studio
2. Run → Run 'app' (Shift+F10 / Ctrl+R)

**On Device:**
1. Enable USB debugging on device
2. Connect via USB
3. Run → Run 'app' in Android Studio

## Important Notes

⚠️ **Current Status**: The build structure is in place, but the project **will not build successfully yet** because:

1. Dependencies (Boost, OpenSSL, etc.) need to be cross-compiled for Android
2. Zorkcoin core libraries need to be built for Android
3. CMakeLists.txt needs complete library linking

See `BUILD.md` for detailed instructions on completing the build setup.

## Testing What Works

Even before the full build works, you can:

1. **Check Project Structure**: Verify all files are in place
2. **Review Code**: Check Java/Kotlin code compiles (without native code)
3. **UI Preview**: Preview layouts in Android Studio
4. **Manifest Validation**: Check AndroidManifest.xml is valid

## Common Commands

```bash
# Clean build
./gradlew clean

# Build debug APK
./gradlew assembleDebug

# Build release APK
./gradlew assembleRelease

# Check Gradle tasks
./gradlew tasks

# View logs on device
adb logcat | grep -i zorkcoin
```

## Troubleshooting

### Gradle Sync Fails

- Check internet connection (needs to download dependencies)
- Verify Android SDK/NDK paths are set correctly
- Try: File → Invalidate Caches / Restart

### Build Errors

- Check NDK version matches gradle.properties
- Verify CMake is installed
- Check that Android SDK is up to date

### Native Code Issues

- Native code won't compile until dependencies are cross-compiled
- See BUILD.md for dependency cross-compilation instructions

## Next Steps

1. Review `BUILD.md` for detailed build instructions
2. Review `PORTING_STATUS.md` for current status
3. Review `SUMMARY.md` for architecture overview
4. Start cross-compiling dependencies (see BUILD.md)

## Getting Help

- Check logcat for runtime errors: `adb logcat`
- Review Android Studio build output
- Check `PORTING_STATUS.md` for known issues
- Review documentation files in `android/` directory

