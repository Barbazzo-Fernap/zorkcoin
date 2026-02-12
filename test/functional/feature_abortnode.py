#!/usr/bin/env python3
# Copyright (c) 2019-present The Bitcoin Core developers
# Distributed under the MIT software license, see the accompanying
# file COPYING or http://www.opensource.org/licenses/mit-license.php.
"""Test bitcoind aborts if can't disconnect a block.

- Start a single node and generate 3 blocks.
- Delete the undo data.
- Mine a fork that requires disconnecting the tip.
- Verify that bitcoind AbortNode's.
"""
from test_framework.test_framework import BitcoinTestFramework
from test_framework.util import get_datadir_path, wait_until_helper
import os
import time


class AbortNodeTest(BitcoinTestFramework):
    def set_test_params(self):
        self.setup_clean_chain = True
        self.num_nodes = 2

    def setup_network(self):
        self.setup_nodes()
        # We'll connect the nodes later

    def run_test(self):
        self.nodes[0].generate(3)

        # Deleting the undo file will result in reorg failure
        datadir = get_datadir_path(self.options.tmpdir, 0)
        os.unlink(os.path.join(datadir, self.chain, 'blocks', 'rev00000.dat'))

        # Connecting to a node with a more work chain will trigger a reorg
        # attempt.
        self.nodes[1].generate(3)
        with self.nodes[0].assert_debug_log(["Failed to disconnect block"]):
            self.connect_nodes(0, 1)
            self.nodes[1].generate(1)

            # Check that node0 aborted
            self.log.info("Waiting for crash")
            # Manually wait for node to stop, allowing non-zero exit codes (abort)
            def node_has_stopped():
                if not self.nodes[0].running:
                    return True
                return_code = self.nodes[0].process.poll()
                if return_code is not None:
                    # Process stopped (even if exit code is non-zero)
                    self.nodes[0].running = False
                    self.nodes[0].rpc_connected = False
                    self.nodes[0].rpc = None
                    return True
                return False
            wait_until_helper(node_has_stopped, timeout=200, timeout_factor=self.nodes[0].timeout_factor)
        self.log.info("Node crashed - now verifying restart fails")
        self.nodes[0].assert_start_raises_init_error()


if __name__ == '__main__':
    AbortNodeTest().main()
