# Copyright (c) 2024-present The Zork Network developers
# Distributed under the MIT software license, see the accompanying
# file COPYING or https://opensource.org/license/mit.

if(NOT ENABLE_WALLET)
  return()
endif()

set(_wallet_src
  ../mweb/mweb_transact.cpp
  ../mweb/mweb_wallet.cpp
  ../interfaces/wallet.cpp
  bdb.cpp
  coincontrol.cpp
  context.cpp
  crypter.cpp
  db.cpp
  feebumper.cpp
  fees.cpp
  load.cpp
  reserve.cpp
  rpcdump.cpp
  rpcwallet.cpp
  salvage.cpp
  scriptpubkeyman.cpp
  txassembler.cpp
  txlist.cpp
  txrecord.cpp
  wallet.cpp
  walletdb.cpp
  walletutil.cpp
  coinselection.cpp
)
if(USE_SQLITE)
  list(APPEND _wallet_src sqlite.cpp)
endif()

add_library(bitcoin_wallet STATIC ${_wallet_src})
zorkcoin_target_common(bitcoin_wallet)
if(BDB_CFLAGS_LIST)
  target_compile_options(bitcoin_wallet PRIVATE ${BDB_CFLAGS_LIST})
endif()

add_library(bitcoin_wallet_tool STATIC wallettool.cpp)
zorkcoin_target_common(bitcoin_wallet_tool)
