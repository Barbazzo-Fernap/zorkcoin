# Copyright (c) 2024-present The Zork Network developers
# Distributed under the MIT software license, see the accompanying
# file COPYING or https://opensource.org/license/mit.

set(_gen_py ${CMAKE_SOURCE_DIR}/cmake/json_raw_header.py)
set(_raw ${CMAKE_SOURCE_DIR}/src/bench/data/block413567.raw)
set(_raw_out ${CMAKE_CURRENT_BINARY_DIR}/bench/data/block413567.raw.h)
add_custom_command(
  OUTPUT ${_raw_out}
  COMMAND ${CMAKE_COMMAND} -E make_directory ${CMAKE_CURRENT_BINARY_DIR}/bench/data
  COMMAND Python3::Interpreter ${_gen_py} ${_raw} ${_raw_out}
  DEPENDS ${_raw} ${_gen_py}
)

add_executable(bench_zorkcoin
  addrman.cpp
  bench_bitcoin.cpp
  bench.cpp
  block_assemble.cpp
  checkblock.cpp
  checkqueue.cpp
  data.cpp
  duplicate_inputs.cpp
  examples.cpp
  rollingbloom.cpp
  chacha20.cpp
  chacha_poly_aead.cpp
  crypto_hash.cpp
  ccoins_caching.cpp
  gcs_filter.cpp
  hashpadding.cpp
  merkle_root.cpp
  mempool_eviction.cpp
  mempool_stress.cpp
  nanobench.cpp
  rpc_blockchain.cpp
  rpc_mempool.cpp
  util_time.cpp
  verify_script.cpp
  base58.cpp
  bech32.cpp
  lockedpool.cpp
  poly1305.cpp
  prevector.cpp
  ${_raw_out}
)
if(ENABLE_WALLET)
  target_sources(bench_zorkcoin PRIVATE
    coin_selection.cpp
    wallet_balance.cpp
  )
endif()

target_include_directories(bench_zorkcoin PRIVATE
  ${ZORKCOIN_COMMON_INCLUDES}
  ${CMAKE_CURRENT_BINARY_DIR}
)
# Link order matches src/Makefile.bench.include bench_bench_zorkcoin_LDADD; test_util must stay inside --start-group.
target_link_libraries(bench_zorkcoin PRIVATE ${ZORKCOIN_LINKER_GROUP_START})
target_link_libraries(bench_zorkcoin PRIVATE bitcoin_server)
if(ENABLE_WALLET)
  target_link_libraries(bench_zorkcoin PRIVATE bitcoin_wallet)
endif()
target_link_libraries(bench_zorkcoin PRIVATE
  bitcoin_common
  bitcoin_util
  bitcoin_consensus
  ${BITCOIN_CRYPTO_LIBS}
  test_util
  leveldb
  crc32c
  secp256k1
  bitcoin_libmw
)
if(EMBEDDED_UNIVALUE)
  target_link_libraries(bench_zorkcoin PRIVATE univalue)
else()
  target_link_libraries(bench_zorkcoin PRIVATE PkgConfig::libunivalue)
endif()
if(NOT WIN32)
  target_link_libraries(bench_zorkcoin PRIVATE PkgConfig::libevent_pthreads)
endif()
target_link_libraries(bench_zorkcoin PRIVATE PkgConfig::libevent)
if(ENABLE_ZMQ_VALUE)
  target_link_libraries(bench_zorkcoin PRIVATE bitcoin_zmq)
endif()
if(ZORKCOIN_ATOMIC_LIB)
  target_link_libraries(bench_zorkcoin PRIVATE ${ZORKCOIN_ATOMIC_LIB})
endif()
target_link_libraries(bench_zorkcoin PRIVATE ${ZORKCOIN_LINKER_GROUP_END})
target_link_libraries(bench_zorkcoin PRIVATE
  Boost::filesystem
  Boost::thread
  Boost::system
  OpenSSL::SSL
  OpenSSL::Crypto
  fmt::fmt
  Threads::Threads
)
if(ENABLE_WALLET)
  target_link_libraries(bench_zorkcoin PRIVATE ${BDB_LIBS})
  if(USE_SQLITE)
    target_link_libraries(bench_zorkcoin PRIVATE PkgConfig::sqlite3)
  endif()
endif()
if(ENABLE_ZMQ_VALUE)
  target_link_libraries(bench_zorkcoin PRIVATE PkgConfig::libzmq)
endif()
if(HAVE_MINIUPNPC)
  target_link_libraries(bench_zorkcoin PRIVATE PkgConfig::miniupnpc)
endif()
set_target_properties(bench_zorkcoin PROPERTIES
  RUNTIME_OUTPUT_DIRECTORY ${CMAKE_BINARY_DIR}/src/bench
)
