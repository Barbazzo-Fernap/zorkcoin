# Copyright (c) 2024-present The Zork Network developers
# Distributed under the MIT software license, see the accompanying
# file COPYING or https://opensource.org/license/mit.

#=============================
# Common include paths and helpers
#=============================
set(ZORKCOIN_COMMON_INCLUDES
  ${CMAKE_BINARY_DIR}/src
  ${CMAKE_SOURCE_DIR}/src
  ${CMAKE_SOURCE_DIR}/src/secp256k1-zkp/include
  ${CMAKE_SOURCE_DIR}/src/libmw/include
  ${CMAKE_SOURCE_DIR}/src/libmw/deps/caches/include
  ${CMAKE_SOURCE_DIR}/src/libmw/deps/ghc/include
  ${CMAKE_SOURCE_DIR}/src/libmw/deps/mio/include
  ${CMAKE_SOURCE_DIR}/src/libmw/deps/crypto/include
  ${CMAKE_SOURCE_DIR}/src/leveldb/include
  ${CMAKE_SOURCE_DIR}/src/leveldb/helpers/memenv
)

if(EMBEDDED_UNIVALUE)
  list(APPEND ZORKCOIN_COMMON_INCLUDES ${CMAKE_SOURCE_DIR}/src/univalue/include)
endif()

file(MAKE_DIRECTORY ${CMAKE_CURRENT_BINARY_DIR}/obj)
add_custom_command(
  OUTPUT ${CMAKE_CURRENT_BINARY_DIR}/obj/build.h
  COMMAND ${CMAKE_SOURCE_DIR}/share/genbuild.sh
    ${CMAKE_CURRENT_BINARY_DIR}/obj/build.h
    ${CMAKE_SOURCE_DIR}
  COMMENT "Generating build.h"
  VERBATIM
)
add_custom_target(gen_build_header
  DEPENDS ${CMAKE_CURRENT_BINARY_DIR}/obj/build.h
)

function(zorkcoin_target_common name)
  target_include_directories(${name} PRIVATE ${ZORKCOIN_COMMON_INCLUDES})
  if(ENABLE_DEBUG)
    target_compile_definitions(${name} PRIVATE DEBUG DEBUG_LOCKORDER)
  endif()
endfunction()

add_subdirectory(libmw)
add_subdirectory(crypto)
add_subdirectory(util)
add_subdirectory(consensus)
add_subdirectory(common)
add_subdirectory(wallet)
add_subdirectory(zmq)

#=============================
# Core static libraries
#=============================
add_library(bitcoin_cli STATIC
  compat/stdin.cpp
  rpc/client.cpp
)
zorkcoin_target_common(bitcoin_cli)

add_subdirectory(test/util)

set(_server_src
  addrdb.cpp
  addrman.cpp
  banman.cpp
  blockencodings.cpp
  blockfilter.cpp
  chain.cpp
  consensus/tx_verify.cpp
  dbwrapper.cpp
  flatfile.cpp
  httprpc.cpp
  httpserver.cpp
  index/base.cpp
  index/blockfilterindex.cpp
  index/txindex.cpp
  init.cpp
  interfaces/chain.cpp
  interfaces/node.cpp
  miner.cpp
  mweb/mweb_miner.cpp
  mweb/mweb_node.cpp
  net.cpp
  net_processing.cpp
  node/coin.cpp
  node/coinstats.cpp
  node/context.cpp
  node/psbt.cpp
  node/transaction.cpp
  node/ui_interface.cpp
  noui.cpp
  policy/fees.cpp
  policy/rbf.cpp
  policy/settings.cpp
  pow.cpp
  rest.cpp
  rpc/blockchain.cpp
  rpc/mining.cpp
  rpc/misc.cpp
  rpc/net.cpp
  rpc/rawtransaction.cpp
  rpc/server.cpp
  script/sigcache.cpp
  shutdown.cpp
  signet.cpp
  timedata.cpp
  torcontrol.cpp
  txdb.cpp
  txrequest.cpp
  txmempool.cpp
  validation.cpp
  validationinterface.cpp
  versionbits.cpp
)
if(ENABLE_WALLET)
  list(APPEND _server_src wallet/init.cpp)
else()
  list(APPEND _server_src dummywallet.cpp)
endif()

add_library(bitcoin_server STATIC ${_server_src})
zorkcoin_target_common(bitcoin_server)

# GNU ld: static libbitcoin_* have circular refs (init<->wallet, server<->zmq/libmw).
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

# zorkcoin_qt LDADD order (src/Makefile.qt.include): libbitcoinqt, server, wallet?, zmq?, cli, common, util, …
function(zorkcoin_link_qt_exe target)
  target_link_libraries(${target} PRIVATE bitcoin_qt_static)
  target_link_libraries(${target} PRIVATE ${ZORKCOIN_LINKER_GROUP_START})
  target_link_libraries(${target} PRIVATE bitcoin_server)
  if(ENABLE_WALLET)
    target_link_libraries(${target} PRIVATE bitcoin_util bitcoin_wallet)
  endif()
  if(ENABLE_ZMQ_VALUE)
    target_link_libraries(${target} PRIVATE bitcoin_zmq)
  endif()
  target_link_libraries(${target} PRIVATE bitcoin_cli)
  target_link_libraries(${target} PRIVATE bitcoin_common bitcoin_util)
  if(EMBEDDED_UNIVALUE)
    target_link_libraries(${target} PRIVATE univalue)
  else()
    target_link_libraries(${target} PRIVATE PkgConfig::libunivalue)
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
  target_link_libraries(${target} PRIVATE ${ZORKCOIN_LINKER_GROUP_END})
  zorkcoin_link_zorkcoin_bin_ldadd_system(${target})
endfunction()

# Qt test binary LDADD (src/Makefile.qttest.include)
function(zorkcoin_link_qt_test_exe target)
  target_link_libraries(${target} PRIVATE ${ZORKCOIN_LINKER_GROUP_START})
  target_link_libraries(${target} PRIVATE bitcoin_server test_util)
  if(ENABLE_WALLET)
    target_link_libraries(${target} PRIVATE bitcoin_util bitcoin_wallet)
  endif()
  if(ENABLE_ZMQ_VALUE)
    target_link_libraries(${target} PRIVATE bitcoin_zmq)
  endif()
  target_link_libraries(${target} PRIVATE bitcoin_cli bitcoin_common bitcoin_util)
  if(EMBEDDED_UNIVALUE)
    target_link_libraries(${target} PRIVATE univalue)
  else()
    target_link_libraries(${target} PRIVATE PkgConfig::libunivalue)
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
  add_executable(genesis_mineinfo ${CMAKE_SOURCE_DIR}/contrib/genesis/genesis_mineinfo.cpp)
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
  )
  zorkcoin_target_common(bitcoinconsensus)
  target_compile_definitions(bitcoinconsensus PRIVATE BUILD_BITCOIN_INTERNAL)
  target_include_directories(bitcoinconsensus PRIVATE
    ${CMAKE_CURRENT_BINARY_DIR}/obj
    ${CMAKE_SOURCE_DIR}/src/secp256k1-zkp/include
  )
  target_link_libraries(bitcoinconsensus PRIVATE
    bitcoin_consensus
    ${BITCOIN_CRYPTO_LIBS}
    secp256k1
    OpenSSL::Crypto
    fmt::fmt
    bitcoin_libmw
  )
  install(TARGETS bitcoinconsensus LIBRARY DESTINATION ${CMAKE_INSTALL_LIBDIR} OPTIONAL)
  install(FILES ${CMAKE_CURRENT_SOURCE_DIR}/script/bitcoinconsensus.h DESTINATION ${CMAKE_INSTALL_INCLUDEDIR})
endif()

#=============================
# Tests, benchmarks, and fuzz
#=============================
if(ENABLE_TESTS AND NOT ENABLE_FUZZ)
  add_subdirectory(test)
endif()

if(ENABLE_BENCH AND NOT ENABLE_FUZZ)
  add_subdirectory(bench)
endif()

if(ENABLE_FUZZ)
  add_subdirectory(test/fuzz)
endif()

#=============================
# Qt GUI
#=============================
if(NOT ENABLE_FUZZ)
  string(TOLOWER "${WITH_GUI}" _gui)
  set(_with_qt OFF)
  if(NOT _gui STREQUAL "no")
    if(_gui STREQUAL "qt5" OR _gui STREQUAL "yes")
      set(_with_qt ON)
    elseif(_gui STREQUAL "auto")
      find_package(Qt5 5.5 QUIET COMPONENTS Core Widgets Network)
      if(Qt5_FOUND)
        set(_with_qt ON)
      endif()
    endif()
  endif()
  if(_with_qt)
    add_subdirectory(qt)
  endif()
endif()

#=============================
# Install shipped programs + man pages (Automake-style; tests/bench are not installed)
#=============================
if(NOT ENABLE_FUZZ)
  set(_install_bins "")
  if(WITH_DAEMON AND TARGET zorkcoind)
    list(APPEND _install_bins zorkcoind)
  endif()
  if(BUILD_MULTIPROCESS AND TARGET zorkcoin-node)
    list(APPEND _install_bins zorkcoin-node)
  endif()
  if(ENABLE_UTIL_CLI AND TARGET zorkcoin-cli)
    list(APPEND _install_bins zorkcoin-cli)
  endif()
  if(ENABLE_UTIL_TX AND TARGET zorkcoin-tx)
    list(APPEND _install_bins zorkcoin-tx)
  endif()
  if(ENABLE_WALLET AND ENABLE_UTIL_WALLET AND TARGET zorkcoin-wallet)
    list(APPEND _install_bins zorkcoin-wallet)
  endif()
  if(TARGET zorkcoin-qt)
    list(APPEND _install_bins zorkcoin-qt)
  endif()
  if(BUILD_MULTIPROCESS AND TARGET zorkcoin-gui)
    list(APPEND _install_bins zorkcoin-gui)
  endif()
  if(_install_bins)
    install(TARGETS ${_install_bins} RUNTIME DESTINATION ${CMAKE_INSTALL_BINDIR} OPTIONAL)
  endif()
  if(TARGET genesis_mineinfo)
    install(TARGETS genesis_mineinfo RUNTIME DESTINATION ${CMAKE_INSTALL_BINDIR} OPTIONAL)
  endif()

  if(ENABLE_MAN)
    set(_man_install "")
    if(WITH_DAEMON AND TARGET zorkcoind)
      list(APPEND _man_install ${CMAKE_SOURCE_DIR}/doc/man/zorkcoind.1)
    endif()
    if(TARGET zorkcoin-qt)
      list(APPEND _man_install ${CMAKE_SOURCE_DIR}/doc/man/zorkcoin-qt.1)
    endif()
    if(ENABLE_UTIL_CLI AND TARGET zorkcoin-cli)
      list(APPEND _man_install ${CMAKE_SOURCE_DIR}/doc/man/zorkcoin-cli.1)
    endif()
    if(ENABLE_UTIL_TX AND TARGET zorkcoin-tx)
      list(APPEND _man_install ${CMAKE_SOURCE_DIR}/doc/man/zorkcoin-tx.1)
    endif()
    if(ENABLE_WALLET AND ENABLE_UTIL_WALLET AND TARGET zorkcoin-wallet)
      list(APPEND _man_install ${CMAKE_SOURCE_DIR}/doc/man/zorkcoin-wallet.1)
    endif()
    if(_man_install)
      install(FILES ${_man_install} DESTINATION ${CMAKE_INSTALL_MANDIR}/man1)
    endif()
  endif()
endif()
