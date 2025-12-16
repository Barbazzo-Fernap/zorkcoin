# Building Zorkcoin for Android

This document provides detailed instructions for building the Zorkcoin Android port.

## Overview

The Android port consists of:
1. Native C++ code (zorkcoin core + Android compatibility layer)
2. Java/Kotlin Android Service and UI
3. Cross-compiled dependencies

## Prerequisites

### Required Software

1. **Android Studio** (latest stable version)
   - Android SDK Platform 24+ (Android 7.0+)
   - Android NDK r26 or later
   - CMake 3.22.1 or later

2. **Cross-compilation Tools**
   - Android NDK toolchain
   - GCC or Clang for cross-compilation
   - pkg-config (for dependency management)

3. **Dependencies to Cross-compile**
   - Boost 1.58.0+
   - OpenSSL 1.1.x or 3.x
   - libevent 2.0.21+
   - Berkeley DB 5.3+ (or use SQLite)
   - LevelDB
   - UniValue
   - secp256k1

## Step 1: Set Up Android NDK Toolchain

```bash
# Set NDK path
export ANDROID_NDK=/path/to/android-ndk

# Create standalone toolchain (optional, but recommended)
$ANDROID_NDK/build/tools/make_standalone_toolchain.py \
    --arch arm64 \
    --api 24 \
    --install-dir /tmp/android-toolchain-arm64

export PATH=/tmp/android-toolchain-arm64/bin:$PATH
```

## Step 2: Cross-compile Dependencies

### Option A: Using Build Scripts

Create scripts to cross-compile each dependency for Android. Example for Boost:

```bash
#!/bin/bash
# build_boost_android.sh

export ANDROID_NDK=/path/to/android-ndk
export TOOLCHAIN=$ANDROID_NDK/toolchains/llvm/prebuilt/linux-x86_64
export API=24

export CC=$TOOLCHAIN/bin/aarch64-linux-android$API-clang
export CXX=$TOOLCHAIN/bin/aarch64-linux-android$API-clang++

./bootstrap.sh \
    --prefix=$PWD/android_install \
    --with-libraries=system,filesystem,thread,chrono,program_options

./b2 \
    --prefix=$PWD/android_install \
    toolset=clang-android \
    target-os=android \
    variant=release \
    link=static \
    threading=multi \
    install
```

### Option B: Using Docker

Create a Docker container with all cross-compilation tools pre-configured.

### Option C: Use Pre-built Libraries

If available, use pre-built Android libraries for common dependencies.

## Step 3: Build Zorkcoin Core Libraries

This is the most complex step. You need to:

1. **Modify the build system** to use Android NDK toolchain
2. **Build all core libraries**:
   - libbitcoin_util.a
   - libbitcoin_common.a
   - libbitcoin_consensus.a
   - libbitcoin_server.a
   - libbitcoin_wallet.a (if wallet enabled)
   - libbitcoin_cli.a (optional)

### Using Autotools with Android Toolchain

```bash
export CC=aarch64-linux-android24-clang
export CXX=aarch64-linux-android24-clang++
export AR=aarch64-linux-android-ar
export RANLIB=aarch64-linux-android-ranlib
export STRIP=aarch64-linux-android-strip

# Configure with Android-specific flags
./configure \
    --host=aarch64-linux-android \
    --prefix=/path/to/android_install \
    --with-boost=/path/to/boost_android \
    --with-openssl=/path/to/openssl_android \
    --disable-shared \
    --enable-static \
    --disable-gui \
    --disable-tests \
    --disable-bench

make
```

### Using CMake (Alternative)

You may need to create a CMakeLists.txt for the entire zorkcoin project for better Android integration.

## Step 4: Update CMakeLists.txt

Edit `android/app/src/main/cpp/CMakeLists.txt` to:

1. Point to your cross-compiled dependencies
2. Link against the built zorkcoin libraries
3. Include proper include directories

```cmake
# Example additions to CMakeLists.txt
set(BOOST_ROOT /path/to/boost_android)
set(OPENSSL_ROOT_DIR /path/to/openssl_android)
set(EVENT_ROOT /path/to/libevent_android)

target_link_libraries(zorkcoind_jni
    # Zorkcoin libraries
    ${ZORKCOIN_ROOT}/src/.libs/libbitcoin_server.a
    ${ZORKCOIN_ROOT}/src/.libs/libbitcoin_common.a
    # ... etc
)
```

## Step 5: Build Android APK

### Using Gradle (Command Line)

```bash
cd android
./gradlew assembleDebug
```

The APK will be in `android/app/build/outputs/apk/debug/app-debug.apk`

### Using Android Studio

1. Open `android/` directory in Android Studio
2. Wait for Gradle sync
3. Build → Make Project (Ctrl+F9)
4. Run → Run 'app' (Shift+F10)

## Step 6: Install and Test

### On Emulator

```bash
# Start emulator
emulator -avd <avd_name>

# Install APK
adb install app/build/outputs/apk/debug/app-debug.apk

# View logs
adb logcat | grep -i zorkcoin
```

### On Physical Device

1. Enable USB debugging on device
2. Connect device via USB
3. Install APK via `adb install` or Android Studio
4. Grant necessary permissions
5. Launch app and test daemon start/stop

## Troubleshooting

### Build Errors

1. **Missing headers**: Check include directories in CMakeLists.txt
2. **Linker errors**: Verify library paths and ensure all dependencies are built for correct ABI
3. **NDK version**: Ensure NDK version matches what's specified in gradle.properties

### Runtime Errors

1. **Permission denied**: Check AndroidManifest.xml permissions
2. **Library not found**: Ensure all .so files are included in APK
3. **Crash on start**: Check logcat for native crash logs, use `ndk-stack` to decode

### Performance Issues

1. **Slow sync**: Enable pruning mode (`-prune=<N>`)
2. **High memory usage**: Reduce database cache size
3. **Battery drain**: Optimize network polling frequency

## Next Steps

- [ ] Test on multiple Android versions (24+)
- [ ] Test on different architectures (arm64-v8a, armeabi-v7a)
- [ ] Optimize for mobile resources
- [ ] Add proper error handling and user feedback
- [ ] Implement background sync optimizations

## Additional Resources

- [Android NDK Documentation](https://developer.android.com/ndk)
- [CMake for Android](https://developer.android.com/ndk/guides/cmake)
- [Cross-compiling for Android](https://developer.android.com/ndk/guides/other_build_systems)

