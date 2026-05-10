# Copyright (c) 2024-present The Zork Network developers
# Distributed under the MIT software license, see the accompanying
# file COPYING or https://opensource.org/license/mit.

add_library(bitcoin_common STATIC
  ../base58.cpp
  ../bech32.cpp
  ../bloom.cpp
  ../chainparams.cpp
  ../deploymentinfo.cpp
  ../coins.cpp
  ../compressor.cpp
  ../core_read.cpp
  ../core_write.cpp
  ../key.cpp
  ../key_io.cpp
  ../merkleblock.cpp
  ../mweb/mweb_policy.cpp
  ../netaddress.cpp
  ../netbase.cpp
  ../net_permissions.cpp
  ../outputtype.cpp
  ../policy/feerate.cpp
  ../policy/policy.cpp
  ../protocol.cpp
  ../psbt.cpp
  ../rpc/rawtransaction_util.cpp
  ../rpc/util.cpp
  ../scheduler.cpp
  ../script/address.cpp
  ../script/descriptor.cpp
  ../script/sign.cpp
  ../script/signingprovider.cpp
  ../script/standard.cpp
  ../versionbitsinfo.cpp
  ../warnings.cpp
)
zorkcoin_target_common(bitcoin_common)
