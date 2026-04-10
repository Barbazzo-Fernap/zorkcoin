# ASERT Difficulty Adjustment Analysis — 10 Days Ahead

## Executive Summary

Your chain is ~10 days ahead of schedule with ~5 second block times (target: 150 seconds). This analysis models the expected difficulty, compares your implementation with BCH/Marscoin references, and recommends fixes.

---

## 1. Mathematical Model: Expected Difficulty When 10 Days Ahead

### Scenario
- **Target block time**: 150 seconds (150,000 ms)
- **Actual block time**: ~5 seconds
- **"10 days ahead"**: In wall-clock time that would produce ~5,760 blocks at 150s each, you instead have ~5,760 blocks mined in ~8 hours (at 5s each)
- **Speed ratio**: 150/5 ≈ 30× too fast

### ASERT Formula (simplified)
```
next_target = anchor_target × 2^((time_delta - ideal_time) / halflife)
```
Where `ideal_time = nPowTargetSpacing × (height_delta + 1)`.

When **ahead of schedule**:
- `time_delta` < `ideal_time` → exponent is negative → target decreases → **difficulty increases**

### Expected Difficulty Multiplier
For ~10 days ahead:
- Time "deficit" ≈ 10 × 24 × 3600 × 1000 = 864,000,000 ms
- Half-life = 12 hours = 43,200,000 ms
- Exponent (before 65536 scaling) ≈ -864,000,000 / 43,200,000 ≈ **-20**
- Difficulty multiplier ≈ 2^20 ≈ **1,000,000×**

So ASERT would expect the target to be reduced by ~2^20, i.e. difficulty ~1,000,000× higher than genesis. If this is not happening, something is wrong.

### Time to Reach Equilibrium (if working correctly)
- To 30× difficulty: ~log₂(30) ≈ 5 half-lives
- At 12 hours each: **~2.5 days**
- At 2 hours each: **~10 hours**

---

## 2. Implementation Comparison: Zorkcoin vs BCH Reference

### 2.1 Critical Difference: Time Reference

| Aspect | BCH (Bitcoin ABC) | Zorkcoin |
|--------|-------------------|----------|
| **nTimeDiff source** | `pindexPrev->GetBlockTime()` (parent block) | `pblock->GetBlockTime()` (new block) |
| **Spec alignment** | Matches spec's "current block" = last block in chain | Uses "current block" = block being added |

**BCH code** (aserti32d.cpp):
```cpp
const int64_t nTimeDiff = pindexPrev->GetBlockTime() - anchorTime;
```

**Zorkcoin code** (pow.cpp:43–45):
```cpp
int64_t nTimeCurr = pblock->GetBlockTime();
int64_t nTimeDiff = nTimeCurr - nTimeRef;
```

**Impact**: Using `pblock->nTime` ties difficulty to the block’s own timestamp. With `UpdateTime`, that is `max(MTP+1, GetAdjustedTime())`. If `GetAdjustedTime()` is skewed (e.g. peers’ clocks, NTP), or miners use non-standard timestamps, the difficulty calculation can be biased. BCH’s approach uses the parent’s timestamp and is independent of the new block’s timestamp, which is more robust.

**Recommendation**: Use `pindexLast->GetBlockTime()` for `nTimeCurr` to match BCH and decouple difficulty from the new block’s timestamp.

### 2.2 Height/Expected Time Formula

Both use `ideal_block_time × (height_delta + 1)`. Zorkcoin’s implementation matches the spec.

### 2.3 Fixed-Point / Cubic Approximation

Both use the same exponent decomposition and polynomial. Zorkcoin’s logic matches BCH.

### 2.4 Parameter Comparison

| Parameter | BCH | Marscoin | Zorkcoin |
|-----------|-----|----------|----------|
| Target spacing | 600 s | 150 s (2.5 min) | 150 s (150,000 ms) |
| Half-life | 172,800 s (2 days) | 7,200 s (2 h) per asert-changes | 43,200 s (12 h) |
| Time units | seconds | seconds | **milliseconds** ✓ |

Zorkcoin correctly uses milliseconds end-to-end. The half-life is shorter than BCH (12 h vs 2 d), so adjustment should be faster, not slower.

---

## 3. Likely Causes of Slow or Incorrect Adjustment

### 3.1 Time Reference Bug (pblock vs pindexLast)

If `pblock->nTime` is consistently larger than the parent’s timestamp (e.g. from `GetAdjustedTime()` being ahead, or miners setting future timestamps), then:
- `nTimeDiff` is inflated
- `nTimeDiff - nExpected` is less negative
- Exponent is smaller in magnitude → **less difficulty increase**

**Fix**: Switch to `pindexLast->GetBlockTime()` for `nTimeDiff`, matching BCH.

### 3.2 Half-Life Too Long for Rapid Correction

With a 12-hour half-life and 30× excess speed:
- ~5 half-lives to reach 30× difficulty ≈ 2.5 days
- For a 2.5-minute chain, a shorter half-life is common (e.g. Marscoin’s 2 hours)

**Recommendation**: Consider reducing `nASERTHalfLife` to 1–2 hours (3,600,000–7,200,000 ms) for quicker convergence.

### 3.3 Validation vs Mining Consistency

Validation in `ContextualCheckBlockHeader` correctly calls:
```cpp
nExpectedBits = GetNextWorkRequired(pindexPrev, &block, consensusParams);
```
So both mining and validation use the same function. If the function is wrong, both are wrong in the same way; the chain would still be consistent. The issue is likely in the formula or time reference, not in who calls it.

---

## 4. Recommended Changes

### 4.1 Fix 1: Align Time Reference with BCH (High Priority)

In `pow.cpp`, change:
```cpp
int64_t nTimeCurr = pblock->GetBlockTime();
```
to:
```cpp
int64_t nTimeCurr = pindexLast->GetBlockTime();
```

**Rationale**: Difficulty is based on the chain’s last block, not the block being created. This matches BCH, reduces sensitivity to timestamp manipulation, and may fix the lack of difficulty increase.

### 4.2 Fix 2: Shorten Half-Life (Medium Priority)

In `chainparams.cpp`, consider:
```cpp
// Current
consensus.nASERTHalfLife = 12 * 60 * 60 * 1000;  // 12 hours

// Faster adjustment (e.g. 2 hours, like Marscoin)
consensus.nASERTHalfLife = 2 * 60 * 60 * 1000;   // 2 hours
```

**Effect**: Each 2 hours ahead of schedule doubles difficulty. For 10 days ahead, you still get strong adjustment, but convergence happens in hours instead of days.

### 4.3 Fix 3: Add Debug Logging (Diagnostic)

Temporarily add logging in `GravityAsert`:
```cpp
LogPrint(BCLog::VALIDATION, "ASERT: height=%d nTimeDiff=%ld nExpected=%ld exponent=%ld nBits=0x%08x\n",
    pindexLast->nHeight + 1, nTimeDiff, nExpected, exponent, nResult);
```

Then inspect whether `nTimeDiff`, `nExpected`, and `exponent` behave as expected for a chain that is ahead of schedule.

---

## 5. Sanity Check: Test Case for "10 Days Ahead"

You can add a unit test that simulates a chain 10 days ahead:

```cpp
// Simulate: 576 blocks (1 day at 150s) mined in 1 day at 5s intervals
// → chain is 1 day of blocks but only ~1.3 hours of real time
// → ~22.6× ahead
int64_t genesisTime = 1770399953638;
int nBlocks = 576;
int64_t actualElapsed = nBlocks * 5000;  // 5s per block in ms
// Block i has timestamp genesis + i*5000
// nTimeDiff for last block = 576*5000 = 2,880,000
// nExpected = 150000 * 577 = 86,550,000
// nTimeDiff - nExpected = -83,670,000 (very negative → big difficulty increase)
```

If your implementation increases difficulty in this scenario, the logic is sound and the problem is likely the time reference or parameters in production.

---

## 6. Summary

| Issue | Severity | Action |
|-------|----------|--------|
| Using `pblock` instead of `pindexLast` for time | High | Switch to `pindexLast->GetBlockTime()` |
| 12 h half-life may be slow | Medium | Consider 1–2 hours |
| Lack of diagnostics | Low | Add debug logging for ASERT variables |

The time reference change is the most promising fix. If difficulty still lags after that, shorten the half-life and use the debug logging to verify the exponent and expected vs actual times.
