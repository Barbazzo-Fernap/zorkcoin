# Copyright (c) 2024-present The Zork Network developers
# Distributed under the MIT software license, see the accompanying
# file COPYING or https://opensource.org/license/mit.

add_library(test_fuzz STATIC "${CMAKE_SOURCE_DIR}/src/test/fuzz/fuzz.cpp")
target_include_directories(test_fuzz PRIVATE ${ZORKCOIN_COMMON_INCLUDES})
target_link_libraries(test_fuzz PUBLIC
  bitcoin_server
  bitcoin_common
  bitcoin_util
  bitcoin_consensus
  bitcoin_cli
  ${BITCOIN_CRYPTO_LIBS}
  leveldb
  crc32c
  secp256k1
  bitcoin_libmw
  Boost::filesystem
  Boost::thread
  Boost::system
  OpenSSL::Crypto
  OpenSSL::SSL
  fmt::fmt
  PkgConfig::libevent
  Threads::Threads
)
if(NOT WIN32)
  target_link_libraries(test_fuzz PUBLIC PkgConfig::libevent_pthreads)
endif()
if(EMBEDDED_UNIVALUE)
  target_link_libraries(test_fuzz PUBLIC univalue)
else()
  target_link_libraries(test_fuzz PUBLIC PkgConfig::libunivalue)
endif()
if(ZORKCOIN_ATOMIC_LIB)
  target_link_libraries(test_fuzz PUBLIC ${ZORKCOIN_ATOMIC_LIB})
endif()

add_library(bitcoin_fuzz_suite INTERFACE)
target_link_libraries(bitcoin_fuzz_suite INTERFACE test_fuzz)

include("${CMAKE_SOURCE_DIR}/cmake/generated/FuzzTargets.cmake")
