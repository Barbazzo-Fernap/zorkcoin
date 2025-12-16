cmake_minimum_required(VERSION 3.22.1)
project(zorkcoind_android)

# Android-specific settings
set(CMAKE_CXX_STANDARD 17)
set(CMAKE_CXX_STANDARD_REQUIRED ON)

# Android NDK paths
set(ANDROID_PLATFORM android-24)
set(ANDROID_ABI ${ANDROID_NDK_ABI_NAME})

# Paths - adjust these to point to your zorkcoin source root
set(ZORKCOIN_ROOT ${CMAKE_CURRENT_SOURCE_DIR}/../../../../..)
set(ZORKCOIN_SRC ${ZORKCOIN_ROOT}/src)

# Include directories
include_directories(
    ${ZORKCOIN_SRC}
    ${ZORKCOIN_SRC}/config
    ${ZORKCOIN_ROOT}/build/src/config
    ${CMAKE_CURRENT_SOURCE_DIR}
    ${ANDROID_NDK}/sources/android/native_app_glue
)

# Android compatibility library
add_library(android_compat STATIC
    android_compat.cpp
)

target_include_directories(android_compat PUBLIC
    ${CMAKE_CURRENT_SOURCE_DIR}
)

# JNI library
add_library(zorkcoind_jni SHARED
    zorkcoind_jni.cpp
    zorkcoind_android.cpp
)

target_link_libraries(zorkcoind_jni
    android_compat
    android
    log
)

# Note: This CMakeLists.txt provides the structure but assumes:
# 1. Cross-compiled dependencies (Boost, OpenSSL, libevent, BerkeleyDB) are available
# 2. The full zorkcoin source tree is compiled separately using configure/make
#    and the resulting libraries are linked here
# 3. For a complete build, you would need to:
#    - Cross-compile all dependencies for Android
#    - Build zorkcoin core libraries with Android NDK toolchain
#    - Link everything together

# Example of what would be needed (commented out - requires full build setup):
# 
# target_link_libraries(zorkcoind_jni
#     # Core zorkcoin libraries
#     bitcoin_server
#     bitcoin_common
#     bitcoin_consensus
#     bitcoin_util
#     bitcoin_wallet
#     bitcoin_cli
#     
#     # Dependencies
#     boost_system
#     boost_filesystem
#     boost_thread
#     boost_chrono
#     boost_program_options
#     ssl
#     crypto
#     event
#     event_pthreads
#     db_cxx
#     leveldb
#     univalue
#     secp256k1
#     
#     # Android
#     android_compat
#     android
#     log
# )

# For now, this is a minimal structure showing the integration points

