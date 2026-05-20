# Copyright (c) 2024-present The Zork Network developers
# Distributed under the MIT software license, see the accompanying
# file COPYING or https://opensource.org/license/mit.

add_library(test_fuzz STATIC fuzz.cpp)
# Standalone executables (no libFuzzer at link time): weak main in fuzz.cpp (see configure.ac).
target_compile_definitions(test_fuzz PUBLIC PROVIDE_MAIN_FUNCTION)
target_include_directories(test_fuzz PUBLIC ${ZORKCOIN_COMMON_INCLUDES})

# FUZZ_SUITE_LD_COMMON (src/Makefile): one archive for fuzz.cpp; deps are on the final link line.
function(zorkcoin_fuzz_executable_link name)
  target_link_libraries(${name} PRIVATE
    ${ZORKCOIN_LINKER_GROUP_START}
    test_fuzz
    bitcoin_server
    bitcoin_common
    bitcoin_util
    test_util
    bitcoin_consensus
    bitcoin_cli
  )
  if(EMBEDDED_UNIVALUE)
    target_link_libraries(${name} PRIVATE univalue)
  else()
    target_link_libraries(${name} PRIVATE PkgConfig::libunivalue)
  endif()
  target_link_libraries(${name} PRIVATE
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
    target_link_libraries(${name} PRIVATE PkgConfig::libevent_pthreads)
  endif()
  if(ZORKCOIN_ATOMIC_LIB)
    target_link_libraries(${name} PRIVATE ${ZORKCOIN_ATOMIC_LIB})
  endif()
  target_link_libraries(${name} PRIVATE ${ZORKCOIN_LINKER_GROUP_END})
endfunction()

include(${CMAKE_SOURCE_DIR}/cmake/generated/FuzzTargets.cmake)
