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

/* Must match testnet genesis reward in src/chainparams.cpp (CTestNetParams): static_cast<CAmount>(1LL << 32). */
static constexpr CAmount TESTNET_GENESIS_REWARD = static_cast<CAmount>(1LL << 32);

CScript BuildTestnetGenesisCoinbaseScript()
{
    static const char* const miner_info = "Genesis Fifty-Niner";
    static const char* const motto = "ad astra per aspera";

    CScript script;
    script << static_cast<int64_t>(0);
    script << ParseHex("4361726C");
    script << std::vector<unsigned char>((const unsigned char*)miner_info, (const unsigned char*)miner_info + strlen(miner_info));
    script << std::vector<unsigned char>((const unsigned char*)motto, (const unsigned char*)motto + strlen(motto));

    assert(script.size() <= 100);
    assert(script.size() >= 2);
    return script;
}

CBlock CreateTestnetGenesisBlock(uint64_t nTime, uint64_t nNonce, uint32_t nBits, int32_t nVersion, const CAmount& genesisReward)
{
    const CScript genesisOutputScript = CScript() << ParseHex("040241e2ab92d48de2889fe28891ceb7cf84e28487d18f70c2aed19753e284ae24588d0429a6a46d555360b9f3b83a60a6c49895a62abad18fd8182c0009492308") << OP_CHECKSIG;
    static const char* const genesis_opret_msg =
        "LTC BLK:3093470 -> dd7541bf00674e3c15d2c1115439b5e9b34109a72026d3cdebbf2de4290c426b";
    const CScript genesisOutputScript2 = CScript() << OP_RETURN << std::vector<unsigned char>((const unsigned char*)genesis_opret_msg, (const unsigned char*)genesis_opret_msg + strlen(genesis_opret_msg));

    CMutableTransaction txNew;
    txNew.nVersion = 1;
    txNew.vin.resize(1);
    txNew.vout.resize(2);
    txNew.vin[0].scriptSig = BuildTestnetGenesisCoinbaseScript();
    txNew.vout[0].nValue = genesisReward;
    txNew.vout[0].scriptPubKey = genesisOutputScript;
    txNew.vout[1].nValue = 0;
    txNew.vout[1].scriptPubKey = genesisOutputScript2;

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
    CBlock g = CreateTestnetGenesisBlock(nTime, 0, nBits, 0x20000000, TESTNET_GENESIS_REWARD);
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
    Consensus::Params consensus{};
    consensus.powLimit = uint256S("00000fffffffffffffffffffffffffffffffffffffffffffffffffffffffffff");

    std::atomic<uint64_t> found_nonce{0};
    std::atomic<bool> winner{false};
    std::atomic<uint64_t> total_tried{0};

    const auto t0 = std::chrono::steady_clock::now();

    auto worker = [&](uint64_t start, uint64_t stride) {
        for (uint64_t nonce = start; !winner.load(std::memory_order_acquire); nonce += stride) {
            CBlock genesis = CreateTestnetGenesisBlock(nTime, nonce, nBits, 0x20000000, TESTNET_GENESIS_REWARD);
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
                  << "  " << argv[0] << " print <nTime_ms> <nBits_hex>   # e.g. print 1776680400000 1c10c6f7\n"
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
