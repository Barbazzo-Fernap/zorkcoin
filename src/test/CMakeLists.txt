# Copyright (c) 2024-present The Zork Network developers
# Distributed under the MIT software license, see the accompanying
# file COPYING or https://opensource.org/license/mit.

find_package(Boost REQUIRED COMPONENTS unit_test_framework)

set(_gen_py ${CMAKE_SOURCE_DIR}/cmake/json_raw_header.py)
set(_test_data_dir ${CMAKE_SOURCE_DIR}/src/test/data)
set(_gen_headers "")
foreach(_j IN ITEMS
  script_tests
  base58_encode_decode
  blockfilters
  key_io_valid
  key_io_invalid
  sighash
  tx_invalid
  tx_valid
)
  set(_in ${_test_data_dir}/${_j}.json)
  set(_out ${CMAKE_CURRENT_BINARY_DIR}/test/data/${_j}.json.h)
  add_custom_command(
    OUTPUT ${_out}
    COMMAND ${CMAKE_COMMAND} -E make_directory ${CMAKE_CURRENT_BINARY_DIR}/test/data
    COMMAND Python3::Interpreter ${_gen_py} ${_in} ${_out}
    DEPENDS ${_in} ${_gen_py}
  )
  list(APPEND _gen_headers ${_out})
endforeach()
set(_raw ${_test_data_dir}/asmap.raw)
set(_raw_out ${CMAKE_CURRENT_BINARY_DIR}/test/data/asmap.raw.h)
add_custom_command(
  OUTPUT ${_raw_out}
  COMMAND ${CMAKE_COMMAND} -E make_directory ${CMAKE_CURRENT_BINARY_DIR}/test/data
  COMMAND Python3::Interpreter ${_gen_py} ${_raw} ${_raw_out}
  DEPENDS ${_raw} ${_gen_py}
)
list(APPEND _gen_headers ${_raw_out})

add_executable(test_zorkcoin
  main.cpp
  arith_uint256_tests.cpp
  addrman_tests.cpp
  amount_tests.cpp
  allocator_tests.cpp
  base32_tests.cpp
  base58_tests.cpp
  base64_tests.cpp
  bech32_tests.cpp
  bip32_tests.cpp
  blockchain_tests.cpp
  blockfilter_tests.cpp
  blockfilter_index_tests.cpp
  bloom_tests.cpp
  bswap_tests.cpp
  checkqueue_tests.cpp
  coins_tests.cpp
  compilerbug_tests.cpp
  compress_tests.cpp
  crypto_tests.cpp
  cuckoocache_tests.cpp
  denialofservice_tests.cpp
  descriptor_tests.cpp
  flatfile_tests.cpp
  fs_tests.cpp
  getarg_tests.cpp
  hash_tests.cpp
  interfaces_tests.cpp
  key_io_tests.cpp
  key_tests.cpp
  logging_tests.cpp
  dbwrapper_tests.cpp
  validation_tests.cpp
  mempool_tests.cpp
  merkle_tests.cpp
  merkleblock_tests.cpp
  miner_tests.cpp
  multisig_tests.cpp
  net_tests.cpp
  netbase_tests.cpp
  pmt_tests.cpp
  policy_fee_tests.cpp
  policyestimator_tests.cpp
  pow_tests.cpp
  prevector_tests.cpp
  raii_event_tests.cpp
  random_tests.cpp
  ref_tests.cpp
  reverselock_tests.cpp
  rpc_tests.cpp
  sanity_tests.cpp
  scheduler_tests.cpp
  script_p2sh_tests.cpp
  script_tests.cpp
  script_standard_tests.cpp
  scriptnum_tests.cpp
  kheavyhash_tests.cpp
  serialize_tests.cpp
  settings_tests.cpp
  sighash_tests.cpp
  sigopcount_tests.cpp
  skiplist_tests.cpp
  streams_tests.cpp
  sync_tests.cpp
  system_tests.cpp
  util_threadnames_tests.cpp
  timedata_tests.cpp
  torcontrol_tests.cpp
  transaction_tests.cpp
  txindex_tests.cpp
  txrequest_tests.cpp
  txvalidation_tests.cpp
  txvalidationcache_tests.cpp
  uint256_tests.cpp
  util_tests.cpp
  validation_block_tests.cpp
  validation_chainstate_tests.cpp
  validation_chainstatemanager_tests.cpp
  validation_flush_tests.cpp
  validationinterface_tests.cpp
  versionbits_tests.cpp
  ${_gen_headers}
)
target_include_directories(test_zorkcoin PRIVATE
  ${ZORKCOIN_COMMON_INCLUDES}
  ${CMAKE_CURRENT_BINARY_DIR}/test/data
  ${CMAKE_SOURCE_DIR}/src/libmw/test/framework/include
)
target_compile_definitions(test_zorkcoin PRIVATE BOOST_TEST_DYN_LINK)
# Order matches Makefile.test.include; --start-group for GNU ld (init<->wallet, server<->zmq/libmw).
target_link_libraries(test_zorkcoin PRIVATE ${ZORKCOIN_LINKER_GROUP_START})
target_link_libraries(test_zorkcoin PRIVATE test_util)
if(ENABLE_WALLET)
  target_link_libraries(test_zorkcoin PRIVATE bitcoin_wallet)
endif()
target_link_libraries(test_zorkcoin PRIVATE
  bitcoin_server
  bitcoin_cli
  bitcoin_common
  bitcoin_util
  bitcoin_consensus
  ${BITCOIN_CRYPTO_LIBS}
)
if(EMBEDDED_UNIVALUE)
  target_link_libraries(test_zorkcoin PRIVATE univalue)
else()
  target_link_libraries(test_zorkcoin PRIVATE PkgConfig::libunivalue)
endif()
target_link_libraries(test_zorkcoin PRIVATE
  leveldb
  crc32c
  bitcoin_libmw
  secp256k1
)
if(ENABLE_ZMQ_VALUE)
  target_link_libraries(test_zorkcoin PRIVATE bitcoin_zmq)
endif()
if(ZORKCOIN_ATOMIC_LIB)
  target_link_libraries(test_zorkcoin PRIVATE ${ZORKCOIN_ATOMIC_LIB})
endif()
target_link_libraries(test_zorkcoin PRIVATE ${ZORKCOIN_LINKER_GROUP_END})
target_link_libraries(test_zorkcoin PRIVATE
  Boost::unit_test_framework
  Boost::filesystem
  Boost::thread
  Boost::system
  PkgConfig::libevent
  OpenSSL::Crypto
  OpenSSL::SSL
  fmt::fmt
  Threads::Threads
)
if(NOT WIN32)
  target_link_libraries(test_zorkcoin PRIVATE PkgConfig::libevent_pthreads)
endif()
if(ENABLE_WALLET)
  target_link_libraries(test_zorkcoin PRIVATE ${BDB_LIBS})
  if(USE_SQLITE)
    target_link_libraries(test_zorkcoin PRIVATE PkgConfig::sqlite3)
  endif()
endif()
if(ENABLE_ZMQ_VALUE)
  target_link_libraries(test_zorkcoin PRIVATE PkgConfig::libzmq)
endif()
if(HAVE_MINIUPNPC)
  target_link_libraries(test_zorkcoin PRIVATE PkgConfig::miniupnpc)
endif()

add_test(NAME test_zorkcoin COMMAND test_zorkcoin --catch_system_errors=no)
