# Copyright (c) 2024-present The Zork Network developers
# Distributed under the MIT software license, see the accompanying
# file COPYING or https://opensource.org/license/mit.

# Ubuntu 22.04 LTS Jammy Jellyfish, https://wiki.ubuntu.com/Releases, EOSS in June 2027:
#  - CMake 3.22.1, https://packages.ubuntu.com/jammy/cmake
#
# 3.21+ is required so install(TARGETS ... OPTIONAL) works for partial trees (e.g. install
# after building only some targets without failing on missing libbitcoinconsensus).
cmake_minimum_required(VERSION 3.21)

if(CMAKE_SOURCE_DIR STREQUAL CMAKE_BINARY_DIR)
  message(FATAL_ERROR "In-source builds are not allowed.")
endif()

if(POLICY CMP0171)
  # `codegen` is a reserved target name.
  # See: https://cmake.org/cmake/help/latest/policy/CMP0171.html
  cmake_policy(SET CMP0171 NEW)
endif()

project(ZorkNetworkNode
  VERSION 0.1.2
  DESCRIPTION "Zork Network Node"
  LANGUAGES C CXX
)

#=============================
# Project / Package metadata
#=============================
# clientversion.h / bitcoin-config.h (mirrors define() lines in configure.ac)
set(CLIENT_VERSION_MAJOR ${PROJECT_VERSION_MAJOR})
set(CLIENT_VERSION_MINOR ${PROJECT_VERSION_MINOR})
set(CLIENT_VERSION_REVISION ${PROJECT_VERSION_PATCH})
set(CLIENT_VERSION_BUILD 0)
set(CLIENT_VERSION_IS_RELEASE 1)

#=============================
# CMake module path and includes
#=============================
list(APPEND CMAKE_MODULE_PATH
  ${PROJECT_SOURCE_DIR}/cmake
  ${PROJECT_SOURCE_DIR}/cmake/module
)

include(GNUInstallDirs)
include(FeatureSummary)
enable_testing()
include(Options)
include(ProcessConfigurations)
include(Lcov)

#=============================
# Language setup
#=============================
if(ENABLE_CXX17 OR ENABLE_FUZZ)
  set(CMAKE_CXX_STANDARD 17)
else()
  set(CMAKE_CXX_STANDARD 14)
endif()
set(CMAKE_CXX_STANDARD_REQUIRED ON)
set(CMAKE_CXX_EXTENSIONS OFF)

#=============================
# Compile definitions
#=============================
# CMake Release/MinSizeRel/RelWithDebInfo default to -DNDEBUG; Autotools does not.
# compat/assumptions.h and util/check.h require assertions at runtime.
foreach(_v
  CMAKE_C_FLAGS_RELEASE
  CMAKE_C_FLAGS_RELWITHDEBINFO
  CMAKE_C_FLAGS_MINSIZEREL
  CMAKE_CXX_FLAGS_RELEASE
  CMAKE_CXX_FLAGS_RELWITHDEBINFO
  CMAKE_CXX_FLAGS_MINSIZEREL
)
  if(DEFINED ${_v})
    string(REGEX REPLACE "(^|[ ])-DNDEBUG($|[ ])" "\\1" ${_v} "${${_v}}")
    string(STRIP "${${_v}}" ${_v})
  endif()
endforeach()

# Match autotools: build info / stdio macros
add_compile_definitions(
  HAVE_CONFIG_H
  HAVE_BUILD_INFO
  __STDC_FORMAT_MACROS
)

#=============================
# Feature detection and dependencies
#=============================
include(BitcoinConfig)
include(Dependencies)

#=============================
# Output directories
#=============================
set(CMAKE_RUNTIME_OUTPUT_DIRECTORY ${CMAKE_BINARY_DIR}/src)

#=============================
# Bundled third-party libraries
#=============================
# Embedded crc32c + leveldb (see doc/build-cmake.md)
set(CRC32C_BUILD_TESTS OFF CACHE BOOL "" FORCE)
set(CRC32C_BUILD_BENCHMARKS OFF CACHE BOOL "" FORCE)
set(CRC32C_USE_GLOG OFF CACHE BOOL "" FORCE)
set(CRC32C_INSTALL OFF CACHE BOOL "" FORCE)
set(CRC32C_SUPPRESS_WERROR ON CACHE BOOL "" FORCE)

add_subdirectory(src/crc32c EXCLUDE_FROM_ALL)
set(LEVELDB_BUILD_TESTS OFF CACHE BOOL "" FORCE)
set(LEVELDB_BUILD_BENCHMARKS OFF CACHE BOOL "" FORCE)
set(LEVELDB_INSTALL OFF CACHE BOOL "" FORCE)
set(LEVELDB_BUNDLED_CRC32C ON CACHE BOOL "" FORCE)
add_subdirectory(src/leveldb EXCLUDE_FROM_ALL)

#=============================
# secp256k1-zkp (ExternalProject)
#=============================
include(ExternalProject)
set(SECP_INSTALL_DIR ${CMAKE_BINARY_DIR}/secp256k1-install)
ExternalProject_Add(secp256k1_zkp_ext
  SOURCE_DIR ${CMAKE_SOURCE_DIR}/src/secp256k1-zkp
  BINARY_DIR ${CMAKE_BINARY_DIR}/third_party/secp256k1-build
  INSTALL_DIR ${SECP_INSTALL_DIR}
  BUILD_BYPRODUCTS ${SECP_INSTALL_DIR}/lib/libsecp256k1.a
  DOWNLOAD_COMMAND ""
  UPDATE_COMMAND ""
  # Out-of-tree configure; distclean source if a prior in-tree autotools run left config.status.
  CONFIGURE_COMMAND
    bash ${CMAKE_SOURCE_DIR}/cmake/secp256k1_configure.sh
    <BINARY_DIR> <SOURCE_DIR> <INSTALL_DIR>
    --disable-shared
    --with-pic
    --enable-benchmark=no
    --disable-tests
    --disable-exhaustive-tests
    --with-bignum=no
    --enable-module-generator
    --enable-module-recovery
    --enable-module-commitment
    --enable-module-bulletproof
    --enable-module-aggsig
    --enable-module-schnorrsig
    --enable-module-extrakeys
    --enable-experimental
    --disable-jni
    --disable-openssl-tests
  BUILD_COMMAND ${CMAKE_COMMAND} -E chdir <BINARY_DIR> ${CMAKE_MAKE_PROGRAM}
  INSTALL_COMMAND ${CMAKE_COMMAND} -E chdir <BINARY_DIR> ${CMAKE_MAKE_PROGRAM} install
)

add_library(secp256k1 STATIC IMPORTED GLOBAL)
add_dependencies(secp256k1 secp256k1_zkp_ext)
set_target_properties(secp256k1 PROPERTIES
  IMPORTED_LOCATION ${SECP_INSTALL_DIR}/lib/libsecp256k1.a
  INTERFACE_INCLUDE_DIRECTORIES ${CMAKE_SOURCE_DIR}/src/secp256k1-zkp/include
)

if(EMBEDDED_UNIVALUE)
  add_library(univalue STATIC
    ${CMAKE_SOURCE_DIR}/src/univalue/lib/univalue.cpp
    ${CMAKE_SOURCE_DIR}/src/univalue/lib/univalue_get.cpp
    ${CMAKE_SOURCE_DIR}/src/univalue/lib/univalue_read.cpp
    ${CMAKE_SOURCE_DIR}/src/univalue/lib/univalue_write.cpp
  )
  target_include_directories(univalue PUBLIC
    ${CMAKE_SOURCE_DIR}/src/univalue/include
  )
endif()

#=============================
# Subdirectories
#=============================
# Main tree: [`src/CMakeLists.txt`](src/CMakeLists.txt) orchestrates targets; per-area
# lists live under `src/<area>/CMakeLists.txt` (Bitcoin Core-style layout).
add_subdirectory(src)

#=============================
# IDE convenience targets
#=============================
# CMake Tools / VS Code: the generator's built-in target is usually named `clean`, but it is often
# omitted from the "CMake: Build Target" picker. This alias is a normal custom target so you can
# pick **ide-clean** from the target list (same effect as palette **CMake: Clean**).
add_custom_target(ide-clean
  COMMAND ${CMAKE_COMMAND} --build ${CMAKE_BINARY_DIR} --target clean
  COMMENT "Generator clean (objects/libraries/binaries for this build directory)"
  USES_TERMINAL
)

set(_functional_runner_args "")
if(ENABLE_EXTENDED_FUNCTIONAL_TESTS)
  list(APPEND _functional_runner_args --extended)
endif()
add_custom_target(functional-tests
  COMMAND ${CMAKE_COMMAND} -E env TIMEOUT=15
    ${Python3_EXECUTABLE} ${CMAKE_SOURCE_DIR}/test/functional/test_runner.py ${_functional_runner_args}
  WORKING_DIRECTORY ${CMAKE_SOURCE_DIR}
  COMMENT "Python functional tests (pass --extended via -DENABLE_EXTENDED_FUNCTIONAL_TESTS=ON)"
  USES_TERMINAL
)

feature_summary(WHAT ALL)
