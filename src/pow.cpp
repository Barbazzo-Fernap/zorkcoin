// Copyright (c) 2009-2010 Satoshi Nakamoto
// Copyright (c) 2009-2018 The Bitcoin Core developers
// Distributed under the MIT software license, see the accompanying
// file COPYING or http://www.opensource.org/licenses/mit-license.php.

#include <pow.h>

#include <arith_uint256.h>
#include <chain.h>
#include <logging.h>
#include <primitives/block.h>
#include <uint256.h>
#include <util/serfloat.h>

double GetMyDifficulty(const CBlockIndex* blockindex) {
    if (blockindex == NULL) {
        return 0;
    }
    return ConvertBitsToDouble(blockindex->nBits);
}

double TargetToMyDifficulty(const uint256& target) {
    uint32_t compactTarget = UintToArith256(target).GetCompact();
    return ConvertBitsToDouble(compactTarget);
}

unsigned int GravityAsert(const CBlockIndex* pindexLast, const CBlockHeader *pblock, const Consensus::Params& params) {
    // ASERT algorithm constants
    const int32_t nAnchorHeight = 0; // Genesis block is the anchor for Zorkcoin
    arith_uint256 bnPowLimit = UintToArith256(params.powLimit);

    // Check if we're at the genesis block
    if (pindexLast == NULL || pindexLast->nHeight < nAnchorHeight) {
        return bnPowLimit.GetCompact();
    }

    // Find the anchor block (genesis block at height 0)
    const CBlockIndex* pindexAnchor = pindexLast;
    while (pindexAnchor && pindexAnchor->nHeight > nAnchorHeight) {
        pindexAnchor = pindexAnchor->pprev;
    }

    if (pindexAnchor == NULL || pindexAnchor->nHeight != nAnchorHeight) {
        // This shouldn't happen if the blockchain is valid
        return bnPowLimit.GetCompact();
    }

    // Get target spacing in seconds (Zorkcoin uses milliseconds, so divide by 1000)
    // For mainnet, nPowTargetSpacing is in seconds already (2.5 * 60)
    // For testnet, it's in milliseconds (2.5 * 60 * 1000), so we need to convert
    int64_t nPowTargetSpacingSeconds;
    if (params.nPowTargetSpacing > 30000) {
        // Likely in milliseconds, convert to seconds
        nPowTargetSpacingSeconds = params.nPowTargetSpacing / 1000;
    } else {
        // Already in seconds
        nPowTargetSpacingSeconds = params.nPowTargetSpacing;
    }

    // Calculate time and height differences
    // Zorkcoin uses millisecond timestamps, convert to seconds for ASERT calculation
    int64_t nTimeLast = pindexLast->GetBlockTime();
    int64_t nTimeAnchor = pindexAnchor->GetBlockTime();
    
    // Timestamp is in milliseconds, convert to seconds
    nTimeLast = nTimeLast / 1000;
    nTimeAnchor = nTimeAnchor / 1000;
    
    int64_t nTimeDiff = nTimeLast - nTimeAnchor;
    int64_t nHeightDiff = pindexLast->nHeight - pindexAnchor->nHeight;

    // Get the anchor block target
    arith_uint256 bnAnchorTarget;
    bnAnchorTarget.SetCompact(pindexAnchor->nBits);

    // Calculate the exponent
    // Use params.nASERTHalfLife (in seconds)
    // The exponent represents how many half-lives have passed
    int64_t exponent = ((nTimeDiff - nPowTargetSpacingSeconds * (nHeightDiff + 1)) * 65536) / params.nASERTHalfLife;

    #if 0
    // Safeguard: Limit exponent to prevent extreme difficulty adjustments
    // This prevents issues with very old genesis blocks or timestamp anomalies
    // Limit to approximately ±20 half-lives (covers ~40 hours of deviation)
    // This allows for reasonable adjustments while preventing overflow/underflow
    const int64_t MAX_EXPONENT = 20 * 65536;  // 20 half-lives in fixed-point
    const int64_t MIN_EXPONENT = -20 * 65536; // -20 half-lives in fixed-point
    if (exponent > MAX_EXPONENT) {
        exponent = MAX_EXPONENT;
    } else if (exponent < MIN_EXPONENT) {
        exponent = MIN_EXPONENT;
    }
    #endif

    // Decompose exponent into integer and fractional parts
    int64_t shifts = exponent >> 16;
    uint16_t frac = (uint16_t)exponent;

    // Calculate the factor for the fractional part
    uint64_t factor = 65536ULL + ((195766423245049ULL * frac + 971821376ULL * frac * frac +
                                   5127ULL * frac * frac * frac + (1ULL << 47)) >> 48);

    // Calculate next target
    arith_uint256 bnNext = bnAnchorTarget;
    arith_uint256 bnFactor(factor);
    bnNext *= bnFactor;

    // Apply the integer shifts
    shifts -= 16;
    
    // Safeguard: Limit shifts to prevent extreme values that could cause overflow
    // Maximum shift of ±256 bits (covers the full 256-bit range)
    const int64_t MAX_SHIFT = 256;
    const int64_t MIN_SHIFT = -256;
    if (shifts > MAX_SHIFT) {
        shifts = MAX_SHIFT;
    } else if (shifts < MIN_SHIFT) {
        shifts = MIN_SHIFT;
    }
    
    if (shifts < 0) {
        bnNext >>= -shifts;
    } else if (shifts > 0) {
        bnNext <<= shifts;
    }

    // Ensure the result is within bounds
    if (bnNext > bnPowLimit) {
        bnNext = bnPowLimit;
    }
    // Ensure minimum target (maximum difficulty) - prevent target from becoming too small
    // Set a minimum target of 1 to prevent zero or near-zero targets
    if (bnNext == arith_uint256() || bnNext < arith_uint256(1)) {
        bnNext = arith_uint256(1);
    }

    return bnNext.GetCompact();
}

unsigned int GetNextWorkRequired(const CBlockIndex* pindexLast, const CBlockHeader *pblock, const Consensus::Params& params)
{
    assert(pindexLast != nullptr);
    unsigned int nProofOfWorkLimit = UintToArith256(params.powLimit).GetCompact();

    // Handle min-difficulty blocks for testnet
    if (params.fPowAllowMinDifficultyBlocks)
    {
        // Special difficulty rule for testnet:
        // If the new block's timestamp is more than 2* target spacing
        // then allow mining of a min-difficulty block.
        int64_t nTargetSpacing = params.nPowTargetSpacing;
        // Convert milliseconds to seconds if needed for comparison
        if (nTargetSpacing > 30000) {
            nTargetSpacing = nTargetSpacing / 1000;
        }
        int64_t nTimeLast = pindexLast->GetBlockTime();
        int64_t nTimeBlock = pblock->GetBlockTime();
        // Convert milliseconds to seconds if needed
        if (nTimeLast > 1000000000000LL) {
            nTimeLast = nTimeLast / 1000;
            nTimeBlock = nTimeBlock / 1000;
        }
        if (nTimeBlock > nTimeLast + nTargetSpacing * 2)
            return nProofOfWorkLimit;
    }

    // Use ASERT for all blocks (activates from genesis)
    return GravityAsert(pindexLast, pblock, params);
}

unsigned int CalculateNextWorkRequired(const CBlockIndex* pindexLast, int64_t nFirstBlockTime, const Consensus::Params& params)
{
    // Stub function for backward compatibility with tests
    // ASERT is now used via GetNextWorkRequired -> GravityAsert
    // This function may be called by tests, so we provide a minimal implementation
    if (params.fPowNoRetargeting)
        return pindexLast->nBits;
    
    // Return current difficulty as fallback
    return pindexLast->nBits;
}

bool CheckProofOfWork(uint256 hash, unsigned int nBits, const Consensus::Params& params)
{
    bool fNegative;
    bool fOverflow;
    arith_uint256 bnTarget;

    bnTarget.SetCompact(nBits, &fNegative, &fOverflow);

    // Check range
    if (fNegative || bnTarget == 0 || fOverflow || bnTarget > UintToArith256(params.powLimit))
        return false;

    // Check proof of work matches claimed amount
    if (UintToArith256(hash) > bnTarget)
        return false;

    return true;
}
