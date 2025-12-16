# Zorkcoin Android Port - Documentation Index

This directory contains the Android port of the Zorkcoin blockchain node software. Use this index to navigate the documentation.

## 📚 Documentation Files

### For Getting Started
1. **[README.md](README.md)** - Start here! General overview and introduction to the Android port
2. **[QUICKSTART.md](QUICKSTART.md)** - Quick start guide for developers

### For Building
3. **[BUILD.md](BUILD.md)** - Detailed build instructions (cross-compilation, dependencies, etc.)

### For Understanding
4. **[SUMMARY.md](SUMMARY.md)** - Architecture overview and component descriptions
5. **[PORTING_STATUS.md](PORTING_STATUS.md)** - Current status, what's done, what's TODO

### For Reference
6. **[ANDROID_PORT_SUMMARY.md](../ANDROID_PORT_SUMMARY.md)** - Complete implementation summary (in parent directory)

## 🗂️ Project Structure

```
android/
├── README.md              ← Start here
├── QUICKSTART.md          ← Quick start guide
├── BUILD.md               ← Build instructions
├── SUMMARY.md             ← Architecture overview
├── PORTING_STATUS.md      ← Status tracking
├── INDEX.md               ← This file
└── app/
    ├── src/main/
    │   ├── cpp/          ← Native C++ code
    │   ├── java/         ← Java/Kotlin code
    │   ├── res/          ← Android resources
    │   └── AndroidManifest.xml
    └── build.gradle      ← Build configuration
```

## 🚀 Quick Navigation

### I want to...

- **Understand what this is**: Read [README.md](README.md)
- **Start building immediately**: Read [QUICKSTART.md](QUICKSTART.md)
- **Learn how to build from scratch**: Read [BUILD.md](BUILD.md)
- **Understand the architecture**: Read [SUMMARY.md](SUMMARY.md)
- **See current status**: Read [PORTING_STATUS.md](PORTING_STATUS.md)
- **Get a complete overview**: Read [ANDROID_PORT_SUMMARY.md](../ANDROID_PORT_SUMMARY.md)

## 📋 Current Status

**Framework**: ✅ Complete  
**Build System**: ⚠️ Structure ready, needs dependency cross-compilation  
**Testing**: ⏳ Pending build completion  

See [PORTING_STATUS.md](PORTING_STATUS.md) for detailed status.

## 🔧 Key Components

### Native Code (C++)
- `android_compat.*` - Android compatibility layer
- `zorkcoind_jni.cpp` - JNI wrapper
- `zorkcoind_android.cpp` - Android daemon entry point

### Java Code
- `ZorkcoinDaemonService.java` - Android Service
- `MainActivity.java` - UI for daemon control

### Build Configuration
- `CMakeLists.txt` - CMake configuration
- `build.gradle` - Gradle build files
- `AndroidManifest.xml` - App manifest

## 📝 Next Steps

1. Read [README.md](README.md) for overview
2. Review [BUILD.md](BUILD.md) for build requirements
3. Start cross-compiling dependencies
4. Build core libraries
5. Complete CMakeLists.txt
6. Test on Android emulator/device

## 💡 Tips

- The project structure is complete, but the build requires cross-compiled dependencies
- Start with [QUICKSTART.md](QUICKSTART.md) if you just want to explore
- Use [BUILD.md](BUILD.md) for detailed build instructions
- Check [PORTING_STATUS.md](PORTING_STATUS.md) regularly to track progress

## 📞 Getting Help

- Check logcat: `adb logcat | grep -i zorkcoin`
- Review build output in Android Studio
- Check [PORTING_STATUS.md](PORTING_STATUS.md) for known issues
- Review error messages in build logs

---

**Branch**: `android-port`  
**Last Updated**: 2024

