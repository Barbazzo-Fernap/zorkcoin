// Copyright (c) 2024 Zork Network Node developers
// Android-specific compatibility layer

#ifndef ANDROID_COMPAT_H
#define ANDROID_COMPAT_H

#ifdef __ANDROID__

#include <android/log.h>
#include <jni.h>
#include <string>

// Android logging macros
#define ANDROID_LOG_TAG "ZorkcoinD"

#define LOGI(...) __android_log_print(ANDROID_LOG_INFO, ANDROID_LOG_TAG, __VA_ARGS__)
#define LOGD(...) __android_log_print(ANDROID_LOG_DEBUG, ANDROID_LOG_TAG, __VA_ARGS__)
#define LOGW(...) __android_log_print(ANDROID_LOG_WARN, ANDROID_LOG_TAG, __VA_ARGS__)
#define LOGE(...) __android_log_print(ANDROID_LOG_ERROR, ANDROID_LOG_TAG, __VA_ARGS__)

// Function to get Android data directory from JNI
extern std::string GetAndroidDataDir();

// Set Android data directory from Java side
extern void SetAndroidDataDir(const std::string& dir);

#endif // __ANDROID__

#endif // ANDROID_COMPAT_H

