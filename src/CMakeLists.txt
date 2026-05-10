# Copyright (c) 2024-present The Zork Network developers
# Distributed under the MIT software license, see the accompanying
# file COPYING or https://opensource.org/license/mit.

include("${CMAKE_CURRENT_SOURCE_DIR}/cmake/ZorkcoinSources.cmake")

#=============================
# Common include paths and helpers
#=============================
set(ZORKCOIN_COMMON_INCLUDES
  "${CMAKE_BINARY_DIR}/src"
  "${CMAKE_SOURCE_DIR}/src"
  "${CMAKE_SOURCE_DIR}/src/secp256k1-zkp/include"
  "${CMAKE_SOURCE_DIR}/src/libmw/include"
  "${CMAKE_SOURCE_DIR}/src/libmw/deps/caches/include"
  "${CMAKE_SOURCE_DIR}/src/libmw/deps/ghc/include"
  "${CMAKE_SOURCE_DIR}/src/libmw/deps/mio/include"
  "${CMAKE_SOURCE_DIR}/src/libmw/deps/crypto/include"
  "${CMAKE_SOURCE_DIR}/src/leveldb/include"
  "${CMAKE_SOURCE_DIR}/src/leveldb/helpers/memenv"
)

if(EMBEDDED_UNIVALUE)
  list(APPEND ZORKCOIN_COMMON_INCLUDES "${CMAKE_SOURCE_DIR}/src/univalue/include")
endif()

file(MAKE_DIRECTORY "${CMAKE_CURRENT_BINARY_DIR}/obj")
add_custom_command(
  OUTPUT "${CMAKE_CURRENT_BINARY_DIR}/obj/build.h"
  COMMAND "${CMAKE_SOURCE_DIR}/share/genbuild.sh"
          "${CMAKE_CURRENT_BINARY_DIR}/obj/build.h"
          "${CMAKE_SOURCE_DIR}"
  COMMENT "Generating build.h"
  VERBATIM
)
add_custom_target(gen_build_header DEPENDS "${CMAKE_CURRENT_BINARY_DIR}/obj/build.h")

function(zorkcoin_target_common name)
  target_include_directories(${name} PRIVATE ${ZORKCOIN_COMMON_INCLUDES})
  if(ENABLE_DEBUG)
    target_compile_definitions(${name} PRIVATE DEBUG DEBUG_LOCKORDER)
  endif()
endfunction()

#=============================
# libmw
#=============================
set(LIBMW_SRC ${LIBMW_SOURCES})
if(ENABLE_WALLET)
  list(APPEND LIBMW_SRC ${LIBMW_WALLET_SOURCES})
endif()
add_library(bitcoin_libmw STATIC ${LIBMW_SRC})
zorkcoin_target_common(bitcoin_libmw)
add_dependencies(bitcoin_libmw gen_build_header)

#=============================
# Crypto (SIMD object libraries)
#=============================
set(CRYPTO_BASE ${LIBBITCOIN_CRYPTO_BASE_SOURCES})
if(ENABLE_ASM)
  list(APPEND CRYPTO_BASE "${CMAKE_CURRENT_SOURCE_DIR}/crypto/sha256_sse4.cpp")
endif()
add_library(bitcoin_crypto_base STATIC ${CRYPTO_BASE})
zorkcoin_target_common(bitcoin_crypto_base)
target_link_libraries(bitcoin_crypto_base PUBLIC OpenSSL::Crypto)
if(ENABLE_SSE41)
  add_library(bitcoin_crypto_sse41 STATIC ${LIBBITCOIN_CRYPTO_SSE41_SOURCES})
  zorkcoin_target_common(bitcoin_crypto_sse41)
  target_compile_options(bitcoin_crypto_sse41 PRIVATE -msse4.1)
  target_compile_definitions(bitcoin_crypto_sse41 PRIVATE ENABLE_SSE41)
endif()
if(ENABLE_AVX2)
  add_library(bitcoin_crypto_avx2 STATIC ${LIBBITCOIN_CRYPTO_AVX2_SOURCES})
  zorkcoin_target_common(bitcoin_crypto_avx2)
  target_compile_options(bitcoin_crypto_avx2 PRIVATE -mavx -mavx2)
  target_compile_definitions(bitcoin_crypto_avx2 PRIVATE ENABLE_AVX2)
endif()
if(ENABLE_SHANI)
  add_library(bitcoin_crypto_shani STATIC ${LIBBITCOIN_CRYPTO_SHANI_SOURCES})
  zorkcoin_target_common(bitcoin_crypto_shani)
  target_compile_options(bitcoin_crypto_shani PRIVATE -msse4 -msha)
  target_compile_definitions(bitcoin_crypto_shani PRIVATE ENABLE_SHANI)
endif()

set(BITCOIN_CRYPTO_LIBS bitcoin_crypto_base)
if(ENABLE_SSE41)
  list(APPEND BITCOIN_CRYPTO_LIBS bitcoin_crypto_sse41)
endif()
if(ENABLE_AVX2)
  list(APPEND BITCOIN_CRYPTO_LIBS bitcoin_crypto_avx2)
endif()
if(ENABLE_SHANI)
  list(APPEND BITCOIN_CRYPTO_LIBS bitcoin_crypto_shani)
endif()

#=============================
# Core static libraries
#=============================
add_library(bitcoin_consensus STATIC ${LIBBITCOIN_CONSENSUS_SOURCES})
zorkcoin_target_common(bitcoin_consensus)

add_library(bitcoin_common STATIC ${LIBBITCOIN_COMMON_SOURCES})
zorkcoin_target_common(bitcoin_common)

set(UTIL_SRC ${LIBBITCOIN_UTIL_SOURCES})
add_library(bitcoin_util STATIC ${UTIL_SRC}
  "${CMAKE_CURRENT_BINARY_DIR}/obj/build.h"
)
zorkcoin_target_common(bitcoin_util)
target_include_directories(bitcoin_util PRIVATE "${CMAKE_CURRENT_BINARY_DIR}/obj")
add_dependencies(bitcoin_util gen_build_header)
if(NOT WIN32)
  target_sources(bitcoin_util PRIVATE "${CMAKE_CURRENT_SOURCE_DIR}/util/url.cpp")
endif()
if(ENABLE_GLIBC_BACK_COMPAT)
  target_sources(bitcoin_util PRIVATE "${CMAKE_CURRENT_SOURCE_DIR}/compat/glibc_compat.cpp")
endif()

add_library(bitcoin_cli STATIC ${LIBBITCOIN_CLI_SOURCES})
zorkcoin_target_common(bitcoin_cli)

if(ENABLE_TESTS OR ENABLE_BENCH)
  add_library(test_util STATIC
    "${CMAKE_CURRENT_SOURCE_DIR}/test/util/blockfilter.cpp"
    "${CMAKE_CURRENT_SOURCE_DIR}/test/util/logging.cpp"
    "${CMAKE_CURRENT_SOURCE_DIR}/test/util/mining.cpp"
    "${CMAKE_CURRENT_SOURCE_DIR}/test/util/net.cpp"
    "${CMAKE_CURRENT_SOURCE_DIR}/test/util/setup_common.cpp"
    "${CMAKE_CURRENT_SOURCE_DIR}/test/util/str.cpp"
    "${CMAKE_CURRENT_SOURCE_DIR}/test/util/transaction_utils.cpp"
    "${CMAKE_CURRENT_SOURCE_DIR}/test/util/validation.cpp"
    "${CMAKE_CURRENT_SOURCE_DIR}/test/util/wallet.cpp"
  )
  zorkcoin_target_common(test_util)
endif()

if(ENABLE_WALLET)
  set(WALLET_SRC ${LIBBITCOIN_WALLET_SOURCES})
  if(USE_SQLITE)
    list(APPEND WALLET_SRC "${CMAKE_CURRENT_SOURCE_DIR}/wallet/sqlite.cpp")
  endif()
  add_library(bitcoin_wallet STATIC ${WALLET_SRC})
  zorkcoin_target_common(bitcoin_wallet)
  if(BDB_CFLAGS_LIST)
    target_compile_options(bitcoin_wallet PRIVATE ${BDB_CFLAGS_LIST})
  endif()
  add_library(bitcoin_wallet_tool STATIC ${LIBBITCOIN_WALLET_TOOL_SOURCES})
  zorkcoin_target_common(bitcoin_wallet_tool)
endif()

if(ENABLE_ZMQ_VALUE)
  add_library(bitcoin_zmq STATIC ${LIBBITCOIN_ZMQ_SOURCES})
  zorkcoin_target_common(bitcoin_zmq)
endif()

set(SERVER_SRC ${LIBBITCOIN_SERVER_SOURCES})
if(ENABLE_WALLET)
  list(APPEND SERVER_SRC "${CMAKE_CURRENT_SOURCE_DIR}/wallet/init.cpp")
else()
  list(APPEND SERVER_SRC "${CMAKE_CURRENT_SOURCE_DIR}/dummywallet.cpp")
endif()
add_library(bitcoin_server STATIC ${SERVER_SRC})
zorkcoin_target_common(bitcoin_server)

# GNU ld: static libbitcoin_* have circular refs (init↔wallet, server↔zmq/libmw).
if(NOT WIN32 AND NOT APPLE)
  set(ZORKCOIN_LINKER_GROUP_START -Wl,--start-group)
  set(ZORKCOIN_LINKER_GROUP_END -Wl,--end-group)
else()
  set(ZORKCOIN_LINKER_GROUP_START "")
  set(ZORKCOIN_LINKER_GROUP_END "")
endif()

#=============================
# Link helpers (mirrors Makefile.am *_LDADD)
#=============================
# Static archives only (Makefile.am zorkcoin_bin_ldadd through LIBMW/SECP/LEVELDB).
function(zorkcoin_link_zorkcoin_bin_ldadd_inner target)
  if(ENABLE_WALLET)
    target_link_libraries(${target} PRIVATE bitcoin_wallet)
  endif()
  target_link_libraries(${target} PRIVATE bitcoin_common bitcoin_util)
  if(EMBEDDED_UNIVALUE)
    target_link_libraries(${target} PRIVATE univalue)
  else()
    target_link_libraries(${target} PRIVATE PkgConfig::libunivalue)
  endif()
  if(ENABLE_ZMQ_VALUE)
    target_link_libraries(${target} PRIVATE bitcoin_zmq)
  endif()
  target_link_libraries(${target} PRIVATE
    bitcoin_consensus
    ${BITCOIN_CRYPTO_LIBS}
    leveldb
    crc32c
    secp256k1
    bitcoin_libmw
  )
  if(ENABLE_WALLET)
    target_link_libraries(${target} PRIVATE bitcoin_wallet_tool)
  endif()
  if(ZORKCOIN_ATOMIC_LIB)
    target_link_libraries(${target} PRIVATE ${ZORKCOIN_ATOMIC_LIB})
  endif()
endfunction()

function(zorkcoin_link_zorkcoin_bin_ldadd_system target)
  target_link_libraries(${target} PRIVATE
    Boost::filesystem
    Boost::thread
    Boost::system
    OpenSSL::SSL
    OpenSSL::Crypto
    fmt::fmt
    PkgConfig::libevent
    Threads::Threads
  )
  if(NOT WIN32)
    target_link_libraries(${target} PRIVATE PkgConfig::libevent_pthreads)
  endif()
  if(ENABLE_WALLET)
    target_link_libraries(${target} PRIVATE ${BDB_LIBS})
    if(USE_SQLITE)
      target_link_libraries(${target} PRIVATE PkgConfig::sqlite3)
    endif()
  endif()
  if(ENABLE_ZMQ_VALUE)
    target_link_libraries(${target} PRIVATE PkgConfig::libzmq)
  endif()
  if(HAVE_MINIUPNPC)
    target_link_libraries(${target} PRIVATE PkgConfig::miniupnpc)
  endif()
endfunction()

function(zorkcoin_link_zorkcoin_bin_ldadd target)
  target_link_libraries(${target} PRIVATE ${ZORKCOIN_LINKER_GROUP_START})
  zorkcoin_link_zorkcoin_bin_ldadd_inner(${target})
  target_link_libraries(${target} PRIVATE ${ZORKCOIN_LINKER_GROUP_END})
  zorkcoin_link_zorkcoin_bin_ldadd_system(${target})
endfunction()

function(zorkcoin_link_daemon target)
  target_link_libraries(${target} PRIVATE ${ZORKCOIN_LINKER_GROUP_START})
  target_link_libraries(${target} PRIVATE bitcoin_server)
  zorkcoin_link_zorkcoin_bin_ldadd_inner(${target})
  target_link_libraries(${target} PRIVATE ${ZORKCOIN_LINKER_GROUP_END})
  zorkcoin_link_zorkcoin_bin_ldadd_system(${target})
endfunction()

# zorkcoin_cli_LDADD — no libbitcoin_server / leveldb
function(zorkcoin_link_cli target)
  target_link_libraries(${target} PRIVATE bitcoin_cli)
  if(EMBEDDED_UNIVALUE)
    target_link_libraries(${target} PRIVATE univalue)
  else()
    target_link_libraries(${target} PRIVATE PkgConfig::libunivalue)
  endif()
  target_link_libraries(${target} PRIVATE
    bitcoin_util
    ${BITCOIN_CRYPTO_LIBS}
    bitcoin_libmw
    Boost::filesystem
    Boost::thread
    Boost::system
    OpenSSL::SSL
    OpenSSL::Crypto
    fmt::fmt
    PkgConfig::libevent
    Threads::Threads
  )
  if(NOT WIN32)
    target_link_libraries(${target} PRIVATE PkgConfig::libevent_pthreads)
  endif()
  if(ZORKCOIN_ATOMIC_LIB)
    target_link_libraries(${target} PRIVATE ${ZORKCOIN_ATOMIC_LIB})
  endif()
endfunction()

# zorkcoin_tx_LDADD — no wallet / leveldb / server
function(zorkcoin_link_tx target)
  if(EMBEDDED_UNIVALUE)
    target_link_libraries(${target} PRIVATE univalue)
  else()
    target_link_libraries(${target} PRIVATE PkgConfig::libunivalue)
  endif()
  target_link_libraries(${target} PRIVATE
    bitcoin_common
    bitcoin_util
    bitcoin_consensus
    ${BITCOIN_CRYPTO_LIBS}
    secp256k1
    bitcoin_libmw
    Boost::filesystem
    Boost::thread
    Boost::system
    OpenSSL::SSL
    OpenSSL::Crypto
    fmt::fmt
    Threads::Threads
  )
  if(ZORKCOIN_ATOMIC_LIB)
    target_link_libraries(${target} PRIVATE ${ZORKCOIN_ATOMIC_LIB})
  endif()
endfunction()

# zorkcoin_wallet_LDADD = wallet_tool + zorkcoin_bin_ldadd (no server)
function(zorkcoin_link_wallet_exe target)
  target_link_libraries(${target} PRIVATE bitcoin_wallet_tool)
  zorkcoin_link_zorkcoin_bin_ldadd(${target})
endfunction()

macro(zorkcoin_add_daemon tgt src)
  add_executable(${tgt} ${src} ${ARGN})
  zorkcoin_target_common(${tgt})
  zorkcoin_link_daemon(${tgt})
endmacro()

macro(zorkcoin_add_cli tgt src)
  add_executable(${tgt} ${src} ${ARGN})
  zorkcoin_target_common(${tgt})
  zorkcoin_link_cli(${tgt})
endmacro()

macro(zorkcoin_add_tx tgt src)
  add_executable(${tgt} ${src} ${ARGN})
  zorkcoin_target_common(${tgt})
  zorkcoin_link_tx(${tgt})
endmacro()

macro(zorkcoin_add_wallet_exe tgt src)
  add_executable(${tgt} ${src} ${ARGN})
  zorkcoin_target_common(${tgt})
  zorkcoin_link_wallet_exe(${tgt})
endmacro()

#=============================
# Executables
#=============================
if(WITH_DAEMON AND NOT ENABLE_FUZZ)
  zorkcoin_add_daemon(zorkcoind bitcoind.cpp)
endif()

if(BUILD_MULTIPROCESS AND NOT ENABLE_FUZZ)
  zorkcoin_add_daemon(zorkcoin-node bitcoind.cpp)
endif()

if(ENABLE_UTIL_CLI AND NOT ENABLE_FUZZ)
  zorkcoin_add_cli(zorkcoin-cli bitcoin-cli.cpp)
endif()

if(ENABLE_UTIL_TX AND NOT ENABLE_FUZZ)
  zorkcoin_add_tx(zorkcoin-tx bitcoin-tx.cpp)
endif()

if(ENABLE_WALLET AND ENABLE_UTIL_WALLET AND NOT ENABLE_FUZZ)
  zorkcoin_add_wallet_exe(zorkcoin-wallet bitcoin-wallet.cpp)
endif()

if(NOT ENABLE_FUZZ)
  add_executable(genesis_mineinfo "${CMAKE_SOURCE_DIR}/contrib/genesis/genesis_mineinfo.cpp")
  zorkcoin_target_common(genesis_mineinfo)
  target_link_libraries(genesis_mineinfo PRIVATE
    bitcoin_common bitcoin_util bitcoin_consensus ${BITCOIN_CRYPTO_LIBS}
    leveldb crc32c secp256k1 bitcoin_libmw
    Boost::filesystem Boost::thread Boost::system
    OpenSSL::Crypto fmt::fmt Threads::Threads
  )
  if(EMBEDDED_UNIVALUE)
    target_link_libraries(genesis_mineinfo PRIVATE univalue)
  endif()
  if(ZORKCOIN_ATOMIC_LIB)
    target_link_libraries(genesis_mineinfo PRIVATE ${ZORKCOIN_ATOMIC_LIB})
  endif()
endif()

#=============================
# libbitcoinconsensus
#=============================
if(WITH_LIBS AND NOT ENABLE_FUZZ)
  add_library(bitcoinconsensus SHARED
    ${CMAKE_CURRENT_SOURCE_DIR}/support/cleanse.cpp
    ${CRYPTO_BASE}
    ${LIBBITCOIN_CONSENSUS_SOURCES}
  )
  zorkcoin_target_common(bitcoinconsensus)
  target_compile_definitions(bitcoinconsensus PRIVATE BUILD_BITCOIN_INTERNAL)
  target_include_directories(bitcoinconsensus PRIVATE
    "${CMAKE_CURRENT_BINARY_DIR}/obj"
    "${CMAKE_SOURCE_DIR}/src/secp256k1-zkp/include"
  )
  target_link_libraries(bitcoinconsensus PRIVATE secp256k1 OpenSSL::Crypto fmt::fmt bitcoin_libmw)
  install(TARGETS bitcoinconsensus LIBRARY DESTINATION ${CMAKE_INSTALL_LIBDIR})
  install(FILES ${CMAKE_CURRENT_SOURCE_DIR}/script/bitcoinconsensus.h DESTINATION ${CMAKE_INSTALL_INCLUDEDIR})
endif()

#=============================
# Tests, benchmarks, and fuzz
#=============================
if(ENABLE_TESTS AND NOT ENABLE_FUZZ)
  add_subdirectory(cmake/test_suite)
endif()

if(ENABLE_BENCH AND NOT ENABLE_FUZZ)
  add_subdirectory(cmake/bench)
endif()

if(ENABLE_FUZZ)
  add_subdirectory(cmake/fuzz)
endif()

#=============================
# Qt GUI
#=============================
if(NOT ENABLE_FUZZ)
  string(TOLOWER "${WITH_GUI}" _gui)
  if(NOT _gui STREQUAL "no")
    if(_gui STREQUAL "qt5" OR _gui STREQUAL "yes")
      add_subdirectory(cmake/qt)
    endif()
  endif()
endif()
