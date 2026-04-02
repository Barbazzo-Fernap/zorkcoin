// Copyright (c) The Zorkcoin developers
// SPDX-License-Identifier: MIT
// Optional helper: print testnet genesis PoW inputs and CPU-mine (easy nBits only).
//
// Coinbase / block construction must match chainparams.cpp (CTestNetParams genesis).

#include <amount.h>
#include <arith_uint256.h>
#include <consensus/merkle.h>
#include <consensus/params.h>
#include <primitives/block.h>
#include <primitives/transaction.h>
#include <script/script.h>
#include <uint256.h>
#include <util/strencodings.h>

#include <atomic>
#include <cassert>
#include <chrono>
#include <cstdlib>
#include <cstring>
#include <iostream>
#include <string>
#include <thread>
#include <vector>

namespace {

CScript BuildTestnetGenesisCoinbaseScript()
{
    static const char* const body =
        "LTC 3083009#41eaf2ed1265ac3e0b09e91c68e1d67d43db1b57092823bb54221f70cecc9d73";
    assert(strlen(body) == 76);

    CScript script;
    script << static_cast<int64_t>(0);
    script << std::vector<unsigned char>{0x6c, 0xa0, 0x59, 0x43};
    script << OP_FALSE << OP_IF;
    script << std::vector<unsigned char>{'o', 'r', 'd'};
    script << static_cast<int64_t>(0);
    script << std::vector<unsigned char>((const unsigned char*)body, (const unsigned char*)body + strlen(body));
    script << OP_ENDIF;

    assert(script.size() <= 100);
    assert(script.size() >= 2);
    return script;
}

CBlock CreateTestnetGenesisBlock(uint64_t nTime, uint64_t nNonce, uint32_t nBits, int32_t nVersion, const CAmount& genesisReward)
{
    const CScript genesisOutputScript = CScript() << ParseHex("040241e2ab92d48de2889fe28891ceb7cf84e28487d18f70c2aed19753e284ae24588d0429a6a46d555360b9f3b83a60a6c49895a62abad18fd8182c0009492308") << OP_CHECKSIG;

    CMutableTransaction txNew;
    txNew.nVersion = 1;
    txNew.vin.resize(1);
    txNew.vout.resize(1);
    txNew.vin[0].scriptSig = BuildTestnetGenesisCoinbaseScript();
    txNew.vout[0].nValue = genesisReward;
    txNew.vout[0].scriptPubKey = genesisOutputScript;

    CBlock genesis;
    genesis.nTime = nTime;
    genesis.nBits = nBits;
    genesis.nNonce = nNonce;
    genesis.nVersion = nVersion;
    genesis.vtx.push_back(MakeTransactionRef(std::move(txNew)));
    genesis.hashPrevBlock.SetNull();
    genesis.hashMerkleRoot = BlockMerkleRoot(genesis);
    return genesis;
}

} // namespace

static bool MineCheckProofOfWork(const uint256& hash, unsigned int nBits, const Consensus::Params& params)
{
    bool fNegative;
    bool fOverflow;
    arith_uint256 bnTarget;
    bnTarget.SetCompact(nBits, &fNegative, &fOverflow);
    if (fNegative || bnTarget == 0 || fOverflow || bnTarget > UintToArith256(params.powLimit))
        return false;
    if (UintToArith256(hash) > bnTarget)
        return false;
    return true;
}

static int DoPrint(uint64_t nTime, uint32_t nBits)
{
    const CAmount genesisReward = static_cast<CAmount>(50LL) * COIN;
    CBlock g = CreateTestnetGenesisBlock(nTime, 0, nBits, 0x20000000, genesisReward);
    std::cout << "Feed your ASIC / kheavyhash miner:\n";
    std::cout << "  nTime_ms      " << nTime << "\n";
    std::cout << "  nBits         0x" << std::hex << nBits << std::dec << "\n";
    std::cout << "  nVersion      0x20000000\n";
    std::cout << "  hashMerkleRoot " << g.hashMerkleRoot.GetHex() << "\n";
    std::cout << "  prePowHash    " << g.GetPrePowBlockHeader().GetHash().GetHex() << "\n";
    std::cout << "\nPoW (see CBlockHeader::GetPoWHash in primitives/block.cpp): hash must satisfy CheckProofOfWork(powHash, nBits).\n";
    std::cout << "After mining: set genesis nNonce, then genesis block hash = GetHash(), BIP34Hash = same at height 0.\n";
    return 0;
}

static int DoMine(uint64_t nTime, uint32_t nBits, unsigned nthreads)
{
    const CAmount genesisReward = static_cast<CAmount>(50LL) * COIN;
    Consensus::Params consensus{};
    consensus.powLimit = uint256S("00000fffffffffffffffffffffffffffffffffffffffffffffffffffffffffff");

    std::atomic<uint64_t> found_nonce{0};
    std::atomic<bool> winner{false};
    std::atomic<uint64_t> total_tried{0};

    const auto t0 = std::chrono::steady_clock::now();

    auto worker = [&](uint64_t start, uint64_t stride) {
        for (uint64_t nonce = start; !winner.load(std::memory_order_acquire); nonce += stride) {
            CBlock genesis = CreateTestnetGenesisBlock(nTime, nonce, nBits, 0x20000000, genesisReward);
            const uint256 powHash = genesis.GetBlockHeader().GetPoWHash();
            total_tried.fetch_add(1, std::memory_order_relaxed);
            if (MineCheckProofOfWork(powHash, nBits, consensus)) {
                uint64_t expected = 0;
                if (found_nonce.compare_exchange_strong(expected, nonce)) {
                    winner.store(true, std::memory_order_release);
                    std::cout << "FOUND nonce=" << nonce << "\n";
                    std::cout << "blockHash=" << genesis.GetHash().GetHex() << "\n";
                    std::cout << "powHash=" << powHash.GetHex() << "\n";
                }
                return;
            }
        }
    };

    std::vector<std::thread> threads;
    for (unsigned i = 0; i < nthreads; ++i)
        threads.emplace_back(worker, static_cast<uint64_t>(i), static_cast<uint64_t>(nthreads));
    for (auto& t : threads)
        t.join();

    const auto t1 = std::chrono::steady_clock::now();
    const double sec = std::chrono::duration<double>(t1 - t0).count();
    if (!found_nonce.load()) {
        std::cerr << "No solution in " << sec << "s (" << (total_tried.load() / std::max(0.001, sec)) << " H/s)\n";
        return 1;
    }
    return 0;
}

int main(int argc, char** argv)
{
    if (argc < 2) {
        std::cerr << "Usage:\n"
                  << "  " << argv[0] << " print <nTime_ms> <nBits_hex>   # e.g. print 1775073652484 1f000010\n"
                  << "  " << argv[0] << " mine  <nTime_ms> <nBits_hex> [threads]   # CPU search (easy nBits only)\n";
        return 2;
    }
    const std::string cmd(argv[1]);
    if (argc < 4) {
        std::cerr << "Need nTime_ms and nBits_hex\n";
        return 2;
    }
    const uint64_t nTime = strtoull(argv[2], nullptr, 10);
    const uint32_t nBits = strtoul(argv[3], nullptr, 16);

    if (cmd == "print")
        return DoPrint(nTime, nBits);
    if (cmd == "mine") {
        unsigned nt = std::thread::hardware_concurrency();
        if (nt == 0) nt = 4;
        if (argc >= 5) nt = static_cast<unsigned>(std::max(1, atoi(argv[4])));
        return DoMine(nTime, nBits, nt);
    }
    std::cerr << "Unknown command\n";
    return 2;
}
