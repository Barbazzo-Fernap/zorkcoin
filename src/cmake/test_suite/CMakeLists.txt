# Copyright (c) 2024-present The Zork Network developers
# Distributed under the MIT software license, see the accompanying
# file COPYING or https://opensource.org/license/mit.

include("${CMAKE_SOURCE_DIR}/src/cmake/test_sources.cmake")

find_package(Boost REQUIRED COMPONENTS unit_test_framework)

set(_gen_py "${CMAKE_SOURCE_DIR}/cmake/json_raw_header.py")
set(_test_data_dir "${CMAKE_SOURCE_DIR}/src/test/data")
set(_gen_headers "")
foreach(_j IN ITEMS
    script_tests base58_encode_decode blockfilters key_io_valid key_io_invalid sighash tx_invalid tx_valid)
  set(_in "${_test_data_dir}/${_j}.json")
  set(_out "${CMAKE_CURRENT_BINARY_DIR}/test/data/${_j}.json.h")
  add_custom_command(
    OUTPUT "${_out}"
    COMMAND ${CMAKE_COMMAND} -E make_directory "${CMAKE_CURRENT_BINARY_DIR}/test/data"
    COMMAND Python3::Interpreter "${_gen_py}" "${_in}" "${_out}"
    DEPENDS "${_in}" "${_gen_py}"
  )
  list(APPEND _gen_headers "${_out}")
endforeach()
set(_raw "${_test_data_dir}/asmap.raw")
set(_raw_out "${CMAKE_CURRENT_BINARY_DIR}/test/data/asmap.raw.h")
add_custom_command(
  OUTPUT "${_raw_out}"
  COMMAND ${CMAKE_COMMAND} -E make_directory "${CMAKE_CURRENT_BINARY_DIR}/test/data"
  COMMAND Python3::Interpreter "${_gen_py}" "${_raw}" "${_raw_out}"
  DEPENDS "${_raw}" "${_gen_py}"
)
list(APPEND _gen_headers "${_raw_out}")

add_executable(test_zorkcoin
  ${BITCOIN_TEST_SUITE_SOURCES}
  ${TEST_ZORKCOIN_SOURCES}
  ${_gen_headers}
)
target_include_directories(test_zorkcoin PRIVATE
  ${ZORKCOIN_COMMON_INCLUDES}
  "${CMAKE_CURRENT_BINARY_DIR}/test/data"
  "${CMAKE_SOURCE_DIR}/src/libmw/test/framework/include"
)
target_compile_definitions(test_zorkcoin PRIVATE BOOST_TEST_DYN_LINK)
# Order matches Makefile.test.include; --start-group for GNU ld (init↔wallet, server↔zmq/libmw).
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
