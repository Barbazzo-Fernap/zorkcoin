# Copyright (c) 2024-present The Zork Network developers
# Distributed under the MIT software license, see the accompanying
# file COPYING or https://opensource.org/license/mit.

set(_libmw_src
  src/common/Logger.cpp
  src/crypto/Bulletproofs.cpp
  src/crypto/ConversionUtil.cpp
  src/crypto/MuSig.cpp
  src/crypto/Pedersen.cpp
  src/crypto/PublicKeys.cpp
  src/crypto/Schnorr.cpp
  src/crypto/SecretKeys.cpp
  src/db/CoinDB.cpp
  src/db/LeafDB.cpp
  src/db/MMRInfoDB.cpp
  src/file/File.cpp
  src/mmr/ILeafSet.cpp
  src/mmr/IMMR.cpp
  src/mmr/Index.cpp
  src/mmr/LeafSet.cpp
  src/mmr/LeafSetCache.cpp
  src/mmr/MemMMR.cpp
  src/mmr/MMRUtil.cpp
  src/mmr/PMMRCache.cpp
  src/mmr/PMMR.cpp
  src/mmr/PruneList.cpp
  src/mmr/Segment.cpp
  src/models/block/Block.cpp
  src/models/crypto/Commitment.cpp
  src/models/crypto/PublicKey.cpp
  src/models/tx/Input.cpp
  src/models/tx/Kernel.cpp
  src/models/tx/Output.cpp
  src/models/tx/Transaction.cpp
  src/models/tx/TxBody.cpp
  src/node/BlockValidator.cpp
  src/node/BlockBuilder.cpp
  src/node/CoinsViewCache.cpp
  src/node/CoinsViewDB.cpp
)
if(ENABLE_WALLET)
  list(APPEND _libmw_src
    src/wallet/Keychain.cpp
    src/wallet/TxBuilder.cpp
  )
endif()

add_library(bitcoin_libmw STATIC ${_libmw_src})
zorkcoin_target_common(bitcoin_libmw)
add_dependencies(bitcoin_libmw gen_build_header)
