# Copyright (c) 2024-present The Zork Network developers
# Distributed under the MIT software license, see the accompanying
# file COPYING or https://opensource.org/license/mit.

# Mirror ./configure defaults (see configure.ac). Names are CMake cache variables.
# When adding a new option(), end the help string with a full stop for consistency.

#=============================
# Language and libraries
#=============================
option(ENABLE_CXX17 "Build with C++17 (default off; on for fuzz in autotools)." OFF)
option(ENABLE_WALLET "Build wallet." ON)
set(WITH_SQLITE "AUTO" CACHE STRING "yes|no|auto — sqlite wallet (default AUTO).")
set_property(CACHE WITH_SQLITE PROPERTY STRINGS AUTO yes no)

set(WITH_MINIUPNPC "AUTO" CACHE STRING "yes|no|auto — UPnP support.")
set_property(CACHE WITH_MINIUPNPC PROPERTY STRINGS AUTO yes no)

option(ENABLE_UPNP_DEFAULT "UPnP enabled by default at runtime." OFF)

#=============================
# Tests and benchmarks
#=============================
option(ENABLE_TESTS "Build unit tests." ON)
option(ENABLE_GUI_TESTS "Build Qt unit tests." ON)
option(ENABLE_BENCH "Build benchmarks." ON)
option(ENABLE_EXTENDED_FUNCTIONAL_TESTS "Pass --extended to functional tests (lcov)." OFF)
option(ENABLE_ASERT_REGTEST "ASERT regtest chainparams." OFF)
option(ENABLE_FUZZ "Fuzz targets only (disables normal binaries)." OFF)

#=============================
# GUI
#=============================
set(WITH_GUI "AUTO" CACHE STRING "no|qt5|auto — Qt GUI.")
set_property(CACHE WITH_GUI PROPERTY STRINGS AUTO no qt5 yes)

set(WITH_QRENCODE "AUTO" CACHE STRING "QR in Qt (yes|no|auto).")

#=============================
# Toolchain and diagnostics
#=============================
option(ENABLE_HARDENING "Stack protector, relro, PIE, etc." ON)
option(ENABLE_REDUCE_EXPORTS "Reduce exported symbols." OFF)
option(ENABLE_CCACHE "Prefix CC/CXX with ccache if found." ON)
option(ENABLE_SUPPRESS_EXTERNAL_WARNINGS "Use -isystem for external headers." OFF)
option(ENABLE_DEBUG "Debug flags (-O0 -g3, DEBUG macros)." OFF)
set(WITH_SANITIZERS "" CACHE STRING "Comma-separated -fsanitize list (empty = none).")
option(ENABLE_GPROF "gprof profiling (incompatible with hardening)." OFF)
option(ENABLE_DETERMINISM "Linker flags for reproducible builds (Windows timestamp)." OFF)
option(ENABLE_WERROR "Treat warnings as errors." OFF)
option(ENABLE_LCOV "Coverage instrumentation." OFF)
option(ENABLE_LCOV_BRANCH_COVERAGE "Branch coverage for lcov." OFF)
option(ENABLE_GLIBC_BACK_COMPAT "glibc ABI compatibility wrappers." OFF)
option(ENABLE_THREADLOCAL "thread_local in debug logs (auto when safe)." ON)
option(ENABLE_ASM "Assembly crypto routines + SIMD detection." ON)
option(WITH_SYSTEM_UNIVALUE "Use pkg-config libunivalue instead of bundled." OFF)
option(ENABLE_ZMQ "ZMQ notifications." ON)
set(WITH_LIBMULTIPROCESS "AUTO" CACHE STRING "yes|no|auto.")
set(WITH_MPGEN "AUTO" CACHE STRING "mpgen prefix for cross-builds.")
option(ENABLE_MULTIPROCESS "zorkcoin-node / zorkcoin-gui (experimental)." OFF)
option(ENABLE_SSE2 "SSE2 in scrypt." OFF)
option(ENABLE_MAN "Install man pages." ON)

#=============================
# Targets (utilities, daemon, consensus library)
#=============================
option(WITH_UTILS "Build utility programs umbrella." ON)
option(ENABLE_UTIL_CLI "Build zorkcoin-cli." ON)
option(ENABLE_UTIL_TX "Build zorkcoin-tx." ON)
option(ENABLE_UTIL_WALLET "Build zorkcoin-wallet." ON)
option(WITH_LIBS "Build libbitcoinconsensus." ON)
option(WITH_DAEMON "Build zorkcoind." ON)

option(WITH_INCOMPATIBLE_BDB "Allow Berkeley DB != 4.8." OFF)
option(WITH_BOOST_PROCESS "Find and use Boost.Process." OFF)

set(BDB_CFLAGS "" CACHE STRING "Override Berkeley DB CFLAGS (like autoconf AC_ARG_VAR).")
set(BDB_LIBS "" CACHE STRING "Override Berkeley DB LIBS.")

#=============================
# Derived options (fuzz mode)
#=============================
# Fuzz mode disables normal targets (configure.ac).
if(ENABLE_FUZZ)
  set(ENABLE_WALLET OFF CACHE BOOL "" FORCE)
  set(WITH_UTILS OFF CACHE BOOL "" FORCE)
  set(ENABLE_UTIL_CLI OFF CACHE BOOL "" FORCE)
  set(ENABLE_UTIL_TX OFF CACHE BOOL "" FORCE)
  set(ENABLE_UTIL_WALLET OFF CACHE BOOL "" FORCE)
  set(WITH_LIBS OFF CACHE BOOL "" FORCE)
  set(WITH_DAEMON OFF CACHE BOOL "" FORCE)
  set(WITH_GUI "no" CACHE STRING "" FORCE)
  set(ENABLE_BENCH OFF CACHE BOOL "" FORCE)
  set(ENABLE_ZMQ OFF CACHE BOOL "" FORCE)
  set(ENABLE_CXX17 ON CACHE BOOL "" FORCE)
endif()

if(NOT WITH_UTILS AND NOT ENABLE_FUZZ)
  set(ENABLE_UTIL_CLI OFF CACHE BOOL "" FORCE)
  set(ENABLE_UTIL_TX OFF CACHE BOOL "" FORCE)
  set(ENABLE_UTIL_WALLET OFF CACHE BOOL "" FORCE)
endif()
