# Copyright (c) 2024-present The Zork Network developers
# Distributed under the MIT software license, see the accompanying
# file COPYING or https://opensource.org/license/mit.

include(CheckIncludeFile)
include(CheckSymbolExists)
include(CheckCXXSourceCompiles)
include(CheckCXXCompilerFlag)
include(TestBigEndian)

#=============================
# Endianness
#=============================
test_big_endian(IS_BIG_ENDIAN)
if(IS_BIG_ENDIAN)
  set(WORDS_BIGENDIAN 1)
else()
  set(WORDS_BIGENDIAN 0)
endif()

#=============================
# Package metadata (bitcoin-config.h.in)
#=============================
# Version / package strings (CLIENT_VERSION_* set in top-level CMakeLists.txt)
set(COPYRIGHT_YEAR 2026)
set(COPYRIGHT_HOLDERS "The %s developers")
set(COPYRIGHT_HOLDERS_SUBSTITUTION "Zork Network Node")
set(COPYRIGHT_HOLDERS_FINAL "The Zork Network Node developers")

set(PACKAGE_NAME ${PROJECT_NAME})
set(PACKAGE_VERSION ${PROJECT_VERSION})
set(PACKAGE_STRING "${PROJECT_NAME} ${PROJECT_VERSION}")
set(PACKAGE_BUGREPORT "https://github.com/ZorkNetwork/zorkcoin/issues")
set(PACKAGE_URL "https://zork.network/")
set(PACKAGE_TARNAME "zorkcoin")
set(LT_OBJDIR ".libs/")

if(ENABLE_WALLET)
  set(ENABLE_WALLET_LINE "#define ENABLE_WALLET 1")
else()
  set(ENABLE_WALLET_LINE "/* #undef ENABLE_WALLET */")
endif()

# ENABLE_ZMQ_VALUE set in Dependencies.cmake after pkg-config

# UPnP default line filled after miniupnpc detection in Dependencies.cmake
if(NOT DEFINED USE_UPNP_LINE)
  set(USE_UPNP_LINE "/* #undef USE_UPNP */")
endif()

# Large-file macros (Linux glibc typical)
set(_FILE_OFFSET_BITS 64)
set(_LARGE_FILES 1)

#=============================
# Standard headers
#=============================
check_include_file("endian.h" HAVE_ENDIAN_H)
check_include_file("sys/endian.h" HAVE_SYS_ENDIAN_H)
check_include_file("byteswap.h" HAVE_BYTESWAP_H)
check_include_file("stdio.h" HAVE_STDIO_H)
check_include_file("stdlib.h" HAVE_STDLIB_H)
check_include_file("unistd.h" HAVE_UNISTD_H)
check_include_file("strings.h" HAVE_STRINGS_H)
check_include_file("sys/types.h" HAVE_SYS_TYPES_H)
check_include_file("sys/stat.h" HAVE_SYS_STAT_H)
check_include_file("sys/select.h" HAVE_SYS_SELECT_H)
check_include_file("sys/prctl.h" HAVE_SYS_PRCTL_H)
check_include_file("stdint.h" HAVE_STDINT_H)
check_include_file("string.h" HAVE_STRING_H)
check_include_file("dlfcn.h" HAVE_DLFCN_H)
check_include_file("inttypes.h" HAVE_INTTYPES_H)

#=============================
# libc symbols
#=============================
check_symbol_exists(strerror_r "string.h" HAVE_STRERROR_R)
check_symbol_exists(strnlen "string.h" HAVE_STRNLEN_DECL)
if(HAVE_STRNLEN_DECL)
  set(HAVE_DECL_STRNLEN 1)
else()
  set(HAVE_DECL_STRNLEN 0)
endif()
check_symbol_exists(daemon "unistd.h" HAVE_DECL_DAEMON)
check_symbol_exists(getifaddrs "ifaddrs.h" HAVE_DECL_GETIFADDRS)
check_symbol_exists(freeifaddrs "ifaddrs.h" HAVE_DECL_FREEIFADDRS)

if(HAVE_ENDIAN_H OR HAVE_SYS_ENDIAN_H)
  foreach(sym IN ITEMS
    le16toh
    le32toh
    le64toh
    htole16
    htole32
    htole64
    be16toh
    be32toh
    be64toh
    htobe16
    htobe32
    htobe64
  )
    string(TOUPPER "${sym}" usym)
    check_symbol_exists(${sym} "endian.h;stdint.h;sys/types.h" HAVE_DECL_${usym})
    if(NOT DEFINED HAVE_DECL_${usym})
      set(HAVE_DECL_${usym} 0)
    endif()
  endforeach()
else()
  foreach(usym IN ITEMS
    HAVE_DECL_LE16TOH
    HAVE_DECL_LE32TOH
    HAVE_DECL_LE64TOH
    HAVE_DECL_HTOLE16
    HAVE_DECL_HTOLE32
    HAVE_DECL_HTOLE64
    HAVE_DECL_BE16TOH
    HAVE_DECL_BE32TOH
    HAVE_DECL_BE64TOH
    HAVE_DECL_HTOBE16
    HAVE_DECL_HTOBE32
    HAVE_DECL_HTOBE64
  )
    set(${usym} 0)
  endforeach()
endif()

if(HAVE_BYTESWAP_H)
  check_symbol_exists(bswap_16 "byteswap.h" HAVE_DECL_BSWAP_16)
  check_symbol_exists(bswap_32 "byteswap.h" HAVE_DECL_BSWAP_32)
  check_symbol_exists(bswap_64 "byteswap.h" HAVE_DECL_BSWAP_64)
else()
  set(HAVE_DECL_BSWAP_16 0)
  set(HAVE_DECL_BSWAP_32 0)
  set(HAVE_DECL_BSWAP_64 0)
endif()

#=============================
# Compiler intrinsics and libc features
#=============================
check_cxx_source_compiles("int main(){ (void)__builtin_clzl(0); return 0; }" HAVE_BUILTIN_CLZL)
check_cxx_source_compiles("int main(){ (void)__builtin_clzll(0); return 0; }" HAVE_BUILTIN_CLZLL)

check_cxx_source_compiles("#include <malloc.h>\nint main(){ int f = malloc_info(0, nullptr); return 0; }" HAVE_MALLOC_INFO)
check_cxx_source_compiles("#include <malloc.h>\nint main(){ mallopt(0, 0); return 0; }" HAVE_MALLOPT_ARENA_MAX)

check_cxx_source_compiles("
#include <fcntl.h>
#ifdef __linux__
#ifdef _POSIX_C_SOURCE
#undef _POSIX_C_SOURCE
#endif
#define _POSIX_C_SOURCE 200112L
#endif
int main(){ int f = posix_fallocate(0, 0, 0); return 0; }
" HAVE_POSIX_FALLOCATE
)

check_cxx_source_compiles("#include <unistd.h>\nint main(){ fdatasync(0); return 0; }" HAVE_FDATASYNC)
check_cxx_source_compiles("#include <fcntl.h>\nint main(){ fcntl(0, F_FULLFSYNC, 0); return 0; }" HAVE_FULLFSYNC)
check_cxx_source_compiles("#include <fcntl.h>\nint main(){ open(\"\", O_CLOEXEC); return 0; }" HAVE_O_CLOEXEC)

set(CHAR_EQUALS_INT8 0)
check_cxx_source_compiles("#include <cstdint>\n#include <type_traits>\nint main(){ static_assert(std::is_same<int8_t, char>::value, \"\"); return 0; }" CHAR_EQUALS_INT8_TEST)
if(CHAR_EQUALS_INT8_TEST)
  set(CHAR_EQUALS_INT8 1)
endif()

check_cxx_source_compiles("#include <ctime>\nint main(){ gmtime_r((const time_t*)nullptr, (struct tm*)nullptr); return 0; }" HAVE_GMTIME_R)

check_cxx_source_compiles("
#include <unistd.h>
#include <sys/syscall.h>
#include <linux/random.h>
int main(){ syscall(SYS_getrandom, nullptr, 32, 0); return 0; }
" HAVE_SYS_GETRANDOM
)

check_cxx_source_compiles("#include <unistd.h>\nint main(){ getentropy(nullptr, 32); return 0; }" HAVE_GETENTROPY)

check_cxx_source_compiles("
#include <unistd.h>
#include <sys/random.h>
int main(){ getentropy(nullptr, 32); return 0; }
" HAVE_GETENTROPY_RAND
)

#=============================
# Threads
#=============================
set(CMAKE_THREAD_PREFER_PTHREAD ON)
find_package(Threads REQUIRED)
set(HAVE_PTHREAD ${CMAKE_USE_PTHREADS_INIT})

#=============================
# Boost / OpenSSL feature macros (config.h)
#=============================
set(HAVE_BOOST 1)
set(HAVE_BOOST_SYSTEM 1)
set(HAVE_BOOST_FILESYSTEM 1)
set(HAVE_BOOST_THREAD 1)
if(WITH_BOOST_PROCESS)
  set(HAVE_BOOST_PROCESS 1)
else()
  set(HAVE_BOOST_PROCESS 0)
endif()
if(ENABLE_TESTS AND NOT ENABLE_FUZZ)
  set(HAVE_BOOST_UNIT_TEST_FRAMEWORK 1)
else()
  set(HAVE_BOOST_UNIT_TEST_FRAMEWORK 0)
endif()

set(HAVE_CXX14 1)
if(ENABLE_CXX17 OR ENABLE_FUZZ)
  set(HAVE_CXX17 1)
else()
  set(HAVE_CXX17 0)
endif()

#=============================
# Visibility and export
#=============================
check_cxx_compiler_flag(-fvisibility=hidden HAVE_FUNC_ATTRIBUTE_VISIBILITY_DUMMY)
set(HAVE_FUNC_ATTRIBUTE_VISIBILITY 1)
set(HAVE_FUNC_ATTRIBUTE_DLLEXPORT 0)
set(HAVE_FUNC_ATTRIBUTE_DLLIMPORT 0)

check_cxx_source_compiles("
int foo_def(void) __attribute__((visibility(\"default\")));
int main(){ return 0; }
" HAVE_VISIBILITY_ATTRIBUTE
)

# thread_local (simplified: disable on mingw/freebsd like autotools)
set(HAVE_THREAD_LOCAL 0)
if(ENABLE_THREADLOCAL AND NOT WIN32)
  check_cxx_source_compiles("
#include <thread>
static thread_local int foo = 0;
static void run_thread() { foo++; }
int main(){ for(int i=0;i<10;i++) std::thread(run_thread).detach(); return foo; }
" HAVE_THREAD_LOCAL
)
endif()

#=============================
# Platform defaults (Windows, miniupnpc, sysctl)
#=============================
foreach(w IN ITEMS
  ADVAPI32
  COMCTL32
  COMDLG32
  GDI32
  IPHLPAPI
  KERNEL32
  OLE32
  OLEAUT32
  SHELL32
  SHLWAPI
  SSP
  USER32
  UUID
  WINMM
  WS2_32
)
  set(HAVE_LIB${w} 0)
endforeach()

# miniupnpc headers (filled in Dependencies if found)
set(HAVE_MINIUPNPC_MINIWGET_H 0)
set(HAVE_MINIUPNPC_MINIUPNPC_H 0)
set(HAVE_MINIUPNPC_UPNPCOMMANDS_H 0)
set(HAVE_MINIUPNPC_UPNPERRORS_H 0)

# sysctl etc. - default 0 on Linux
set(HAVE_SYSCTL 0)
set(HAVE_SYSCTL_ARND 0)

set(HAVE_STD__SYSTEM 1)
set(HAVE_WSYSTEM 0)

#=============================
# crc32c helpers (bitcoin-config; used outside leveldb)
#=============================
check_cxx_source_compiles("int main(){ char d=0; const char* a=&d; __builtin_prefetch(a,0,0); return 0; }" HAVE_BUILTIN_PREFETCH)
check_cxx_source_compiles("#include <xmmintrin.h>\nint main(){ char d=0; _mm_prefetch(&d, _MM_HINT_NTA); return 0; }" HAVE_MM_PREFETCH)
set(HAVE_STRONG_GETAUXVAL 0)
set(HAVE_WEAK_GETAUXVAL 0)

set(AC_APPLE_UNIVERSAL_BUILD 0)
set(HAVE_CONSENSUS_LIB 0)
if(WITH_LIBS AND NOT ENABLE_FUZZ)
  set(HAVE_CONSENSUS_LIB 1)
endif()

#=============================
# Qt placeholders (set in Qt CMake)
#=============================
set(QT_STATICPLUGIN 0)
set(QT_QPA_PLATFORM_WINDOWS 0)
set(QT_QPA_PLATFORM_XCB 0)
set(QT_QPA_PLATFORM_COCOA 0)
set(QT_QPA_PLATFORM_MINIMAL 0)
set(QT_QPA_PLATFORM_ANDROID 0)

#=============================
# Optional SIMD (crypto)
#=============================
set(USE_ASM ${ENABLE_ASM})
set(USE_SSE2 ${ENABLE_SSE2})
set(USE_SQLITE 0)
set(USE_QRCODE 0)
set(USE_DBUS 0)
set(ENABLE_SSE41 0)
set(ENABLE_AVX2 0)
set(ENABLE_SHANI 0)
set(ENABLE_ASERT_REGTEST ${ENABLE_ASERT_REGTEST})

if(ENABLE_ASM)
  check_cxx_compiler_flag(-msse4.2 CAN_SSE42)
  if(CAN_SSE42)
    set(ENABLE_SSE42 1)
  else()
    set(ENABLE_SSE42 0)
  endif()
  check_cxx_compiler_flag(-msse4.1 CAN_SSE41)
  if(CAN_SSE41)
    set(ENABLE_SSE41 1)
  endif()
  check_cxx_compiler_flag("-mavx -mavx2" CAN_AVX2)
  if(CAN_AVX2)
    set(ENABLE_AVX2 1)
  endif()
  check_cxx_compiler_flag("-msse4 -msha" CAN_SHANI)
  if(CAN_SHANI)
    set(ENABLE_SHANI 1)
  endif()
else()
  set(ENABLE_SSE42 0)
endif()

set(STDC_HEADERS 1)
set(STRERROR_R_CHAR_P 0)
if(HAVE_STRERROR_R)
  set(HAVE_DECL_STRERROR_R 1)
else()
  set(HAVE_DECL_STRERROR_R 0)
endif()

#=============================
# Atomic library (configure CHECK_ATOMIC)
#=============================
set(ZORKCOIN_ATOMIC_LIB "")
check_cxx_source_compiles("
#include <atomic>
#include <cstdint>
int main(){ std::atomic<int64_t> a{}; int64_t v=5; return (int)a.fetch_add(v); }
" ATOMIC_NO_LIB
)
if(NOT ATOMIC_NO_LIB)
  set(ZORKCOIN_ATOMIC_LIB atomic)
endif()
