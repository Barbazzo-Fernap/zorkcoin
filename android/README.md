# Zorkcoin Android Port

This directory contains the Android port of Zorkcoin node software.

## Overview

The Android port provides a headless daemon service that runs the Zorkcoin blockchain node on Android devices. The daemon runs as an Android Service and can be controlled via the provided Java API.

## Architecture

- **Native C++ Code**: Core blockchain functionality (in `app/src/main/cpp/`)
  - `android_compat.*`: Android-specific compatibility layer
  - `zorkcoind_android.cpp`: Android daemon entry point
  - `zorkcoind_jni.cpp`: JNI wrapper for Java integration

- **Java/Kotlin Code**: Android Service and UI
  - `ZorkcoinDaemonService.java`: Android Service wrapper
  - `MainActivity.java`: Simple UI for daemon control

## Prerequisites

1. **Android Studio** with Android SDK
2. **Android NDK** (r26+ recommended)
3. **Cross-compiled dependencies**:
   - Boost (1.58.0+)
   - OpenSSL (1.1.x or 3.x)
   - libevent (2.0.21+)
   - Berkeley DB (5.3+) or SQLite
   - LevelDB
   - UniValue
   - secp256k1

## Building

### Step 1: Cross-compile Dependencies

The dependencies must be cross-compiled for Android (arm64-v8a and armeabi-v7a). You can use scripts or tools like:
- `depends/` system (modify for Android targets)
- Standalone cross-compilation scripts
- Docker containers with Android toolchains

### Step 2: Build Zorkcoin Core Libraries

The zorkcoin core needs to be compiled for Android using the NDK toolchain. This is a complex process that requires:

1. Creating an Android-specific configure script or CMake build
2. Building all core libraries (bitcoin_server, bitcoin_common, etc.)
3. Linking with the cross-compiled dependencies

### Step 3: Build Android APK

```bash
cd android
./gradlew assembleDebug  # For debug build
./gradlew assembleRelease  # For release build
```

Or use Android Studio:
1. Open `android/` directory in Android Studio
2. Let Gradle sync
3. Build → Make Project
4. Run → Run 'app'

## Usage

### Installing and Running

1. Install the APK on an Android device or emulator (API 24+)
2. Launch the app
3. Use the UI buttons to start/stop the daemon
4. The daemon will run in the background as a Service

### Configuration

The daemon uses the app's private data directory:
- Data directory: `/data/data/network.zork.zorkcoin/files/zorkcoin_data/`
- Config file: `zorkcoin.conf` in the data directory (optional)

### Command Line Arguments

You can pass arguments to the daemon by modifying `ZorkcoinDaemonService.java` in the `startDaemonNative` call, or by creating a config file.

## Current Status

⚠️ **Work in Progress**: This is a framework/structure for the Android port. To make it fully functional:

1. **Complete the build system**: Set up proper cross-compilation of all dependencies
2. **Link core libraries**: Build and link zorkcoin core libraries with Android NDK
3. **Test and debug**: Validate on Android emulator and devices
4. **Optimize**: Add pruning mode, optimize for mobile resources
5. **Handle lifecycle**: Properly handle Android app lifecycle events

## Limitations

- Currently daemon-only (no Qt GUI)
- Requires full node sync (can be memory/disk intensive)
- Network connectivity must be available
- Battery usage may be high during initial sync

## Future Enhancements

- [ ] Pruned node mode for reduced storage
- [ ] Light/SPV mode support
- [ ] Background sync optimization
- [ ] Battery usage optimization
- [ ] Network state handling (WiFi vs mobile data)
- [ ] Optional Qt/QML GUI (if feasible)

## License

Same as Zorkcoin Core - MIT License

