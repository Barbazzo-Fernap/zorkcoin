# Copyright (c) 2024-present The Zork Network developers
# Distributed under the MIT software license, see the accompanying
# file COPYING or https://opensource.org/license/mit.

add_library(bitcoin_consensus STATIC
  ../arith_uint256.cpp
  ../consensus/merkle.cpp
  ../consensus/tx_check.cpp
  ../hash.cpp
  ../primitives/block.cpp
  ../primitives/transaction.cpp
  ../pubkey.cpp
  ../script/bitcoinconsensus.cpp
  ../script/interpreter.cpp
  ../script/script.cpp
  ../script/script_error.cpp
  ../uint256.cpp
  ../util/strencodings.cpp
)
set_target_properties(bitcoin_consensus PROPERTIES POSITION_INDEPENDENT_CODE ON)
zorkcoin_target_common(bitcoin_consensus)
