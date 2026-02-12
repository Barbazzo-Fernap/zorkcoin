#!/usr/bin/env python3
# Copyright (c) 2019-2020 The Bitcoin Core developers
# Distributed under the MIT software license, see the accompanying
# file COPYING or http://www.opensource.org/licenses/mit-license.php.
"""One-off generator for test/functional/data/blockheader_testnet.hex.

Generates Zorkcoin regtest block headers (88-byte format: 64-bit nTime, 64-bit nNonce)
for use by p2p_dos_header_tree.py. Uses regtest so 301 blocks generate quickly.
Run once to create the data file. Then add the printed checkpoint to chainparams
and update expected hashes in p2p_dos_header_tree.py.

Run from test/functional:
  python3 generate_blockheader_testnet_data.py --configfile=../config.ini
"""

from test_framework.messages import CBlockHeader, ToHex
from test_framework.blocktools import create_block, create_coinbase
from test_framework.test_framework import BitcoinTestFramework
import os


# Regtest nBits (minimal difficulty)
REGTEST_NBITS = 0x207fffff


class GenerateBlockheaderTestnetData(BitcoinTestFramework):
    def set_test_params(self):
        self.setup_clean_chain = True
        self.chain = 'regtest'
        self.num_nodes = 1

    def run_test(self):
        node = self.nodes[0]
        # Use longer timeout for generate RPC
        node.rpc_timeout = 120
        self.log.info("Generating 301 blocks on regtest...")
        addr = node.get_deterministic_priv_key().address
        node.generatetoaddress(301, addr)

        # Collect main chain header hex (blocks 0..300)
        main_headers = []
        for height in range(301):
            blkhash = node.getblockhash(height)
            hex_header = node.getblockheader(blkhash, False)
            main_headers.append(hex_header)

        checkpoint_hash = node.getblockhash(300)
        self.log.info("Checkpoint (height 300) hash: %s", checkpoint_hash)

        # Build 2 fork headers (valid PoW, fork off genesis at height 1 and 2)
        genesis_hash_hex = node.getblockhash(0)
        genesis_int = int(genesis_hash_hex, 16)

        # Fork block 1: prev = genesis, different coinbase so different chain
        block_fork_1 = create_block(
            genesis_int,
            create_coinbase(1),
            ntime=node.getblockheader(genesis_hash_hex)['time'] + 60000,
        )
        block_fork_1.nVersion = 0x20000000  # Regtest requires version >= 4 / segwit
        block_fork_1.nBits = REGTEST_NBITS
        block_fork_1.hashMerkleRoot = block_fork_1.calc_merkle_root()
        block_fork_1.solve()

        # Fork block 2: prev = fork block 1
        block_fork_2 = create_block(
            block_fork_1.sha256,
            create_coinbase(2),
            ntime=block_fork_1.nTime + 60000,
        )
        block_fork_2.nVersion = 0x20000000
        block_fork_2.nBits = REGTEST_NBITS
        block_fork_2.hashMerkleRoot = block_fork_2.calc_merkle_root()
        block_fork_2.solve()

        fork_header_1_hex = ToHex(CBlockHeader(block_fork_1))
        fork_header_2_hex = ToHex(CBlockHeader(block_fork_2))
        fork_tip_hash = block_fork_2.hash
        self.log.info("Fork tip (height 2) hash: %s", fork_tip_hash)

        # Write data file: fork: lines first, then main chain
        data_dir = os.path.join(os.path.dirname(os.path.realpath(__file__)), 'data')
        out_path = os.path.join(data_dir, 'blockheader_testnet.hex')
        with open(out_path, 'w', encoding='utf-8') as f:
            f.write('fork:' + fork_header_1_hex + '\n')
            f.write('fork:' + fork_header_2_hex + '\n')
            for line in main_headers:
                f.write(line + '\n')

        self.log.info("Wrote %s", out_path)
        self.log.info("")
        self.log.info("Next steps:")
        self.log.info("  1. Add regtest checkpoint at height 300 in src/chainparams.cpp (CRegTestParams checkpointData):")
        self.log.info("     { 300, uint256S(\"0x%s\")},", checkpoint_hash)
        self.log.info("  2. In p2p_dos_header_tree.py: set self.chain = 'regtest' and update expected hashes:")
        self.log.info("     checkpoint tip hash: %s", checkpoint_hash)
        self.log.info("     fork tip hash: %s", fork_tip_hash)


if __name__ == '__main__':
    GenerateBlockheaderTestnetData().main()
