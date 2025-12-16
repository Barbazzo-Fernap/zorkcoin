// Copyright (c) 2024 Zork Network Node developers
// JNI wrapper for Zorkcoin daemon

#include <jni.h>
#include <string>
#include <thread>
#include <atomic>
#include <memory>
#include <vector>

#ifdef __ANDROID__
#include "android_compat.h"
#endif

// Forward declarations - we'll link against the actual daemon code
extern int AppInitDaemon(int argc, char* argv[], const std::string& dataDir);

static std::unique_ptr<std::thread> g_daemon_thread;
static std::atomic<bool> g_daemon_running(false);
static std::string g_last_error;

extern "C" {

JNIEXPORT jint JNICALL
Java_network_zork_zorkcoin_ZorkcoinDaemonService_startDaemon(
    JNIEnv *env,
    jobject /* this */,
    jstring dataDir,
    jstring confFile)
{
    if (g_daemon_running.load()) {
        LOGW("Daemon already running");
        return 1; // Already running
    }

    const char* data_dir_str = env->GetStringUTFChars(dataDir, nullptr);
    const char* conf_file_str = confFile ? env->GetStringUTFChars(confFile, nullptr) : nullptr;

    std::string data_dir(data_dir_str);
    env->ReleaseStringUTFChars(dataDir, data_dir_str);

    // Set Android data directory
#ifdef __ANDROID__
    SetAndroidDataDir(data_dir);
#endif

    // Build command line arguments
    std::vector<std::string> args;
    args.push_back("zorkcoind");
    args.push_back("-datadir=" + data_dir);
    if (conf_file_str) {
        args.push_back("-conf=" + std::string(conf_file_str));
        env->ReleaseStringUTFChars(confFile, conf_file_str);
    }
    // Add Android-specific defaults
    args.push_back("-daemon=0"); // Don't daemonize, we're already in a service
    args.push_back("-server=1"); // Enable RPC server

    // Convert to argc/argv
    std::vector<char*> argv;
    for (auto& arg : args) {
        argv.push_back(const_cast<char*>(arg.c_str()));
    }
    argv.push_back(nullptr);
    int argc = argv.size() - 1;

    g_daemon_running.store(true);
    g_last_error.clear();

    // Start daemon in a separate thread
    g_daemon_thread = std::make_unique<std::thread>([argc, argv, data_dir]() {
#ifdef __ANDROID__
        LOGI("Starting Zorkcoin daemon thread");
        // The daemon will run until shutdown
        int result = AppInitDaemon(argc, argv.data(), data_dir);
        if (result != 0) {
            LOGE("Daemon exited with error: %d", result);
            g_last_error = "Daemon initialization failed";
        }
        g_daemon_running.store(false);
        LOGI("Zorkcoin daemon thread ended");
#endif
    });

    return 0; // Success
}

JNIEXPORT jint JNICALL
Java_network_zork_zorkcoin_ZorkcoinDaemonService_stopDaemon(
    JNIEnv *env,
    jobject /* this */)
{
    if (!g_daemon_running.load()) {
        return 1; // Not running
    }

#ifdef __ANDROID__
    LOGI("Stopping Zorkcoin daemon");
    // Signal shutdown - the actual shutdown will be handled by the daemon's shutdown mechanism
    g_daemon_running.store(false);
    
    if (g_daemon_thread && g_daemon_thread->joinable()) {
        g_daemon_thread->join();
    }
    g_daemon_thread.reset();
#endif

    return 0; // Success
}

JNIEXPORT jboolean JNICALL
Java_network_zork_zorkcoin_ZorkcoinDaemonService_isRunning(
    JNIEnv *env,
    jobject /* this */)
{
    return g_daemon_running.load() ? JNI_TRUE : JNI_FALSE;
}

JNIEXPORT jstring JNICALL
Java_network_zork_zorkcoin_ZorkcoinDaemonService_getLastError(
    JNIEnv *env,
    jobject /* this */)
{
    return env->NewStringUTF(g_last_error.c_str());
}

} // extern "C"

