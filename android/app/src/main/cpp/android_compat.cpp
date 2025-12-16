// Copyright (c) 2024 Zork Network Node developers
// Android-specific compatibility layer implementation

#ifdef __ANDROID__

#include "android_compat.h"
#include <mutex>

static std::string g_android_data_dir;
static std::mutex g_data_dir_mutex;

std::string GetAndroidDataDir()
{
    std::lock_guard<std::mutex> lock(g_data_dir_mutex);
    return g_android_data_dir;
}

void SetAndroidDataDir(const std::string& dir)
{
    std::lock_guard<std::mutex> lock(g_data_dir_mutex);
    g_android_data_dir = dir;
}

#endif // __ANDROID__

