# CMake parity validation log

 Maintainer log for Autotools vs CMake (see plan checklist in repo docs). Add a row per configuration.

| Date (UTC) | Config ID | Autotools result | CMake result | Binaries / notes | Match? |
|------------|-----------|------------------|--------------|------------------|--------|
| 2026-05-09 | `linux-gcc-release-smoke` (local) | not run in this row | configure+build OK; `zorkcoind`, `zorkcoin-cli`, `zorkcoin-tx`, `zorkcoin-wallet`, `test_zorkcoin`, `bench_zorkcoin`, `genesis_mineinfo`, `libbitcoinconsensus.so` | Removed stray `src/secp256k1-zkp/libsecp256k1-config.h` that broke VPATH secp build; fixed `CHAR_EQUALS_INT8` / `#ifdef` macros; NDEBUG strip; crc32c SSE object `CRC32C_HAVE_CONFIG_H`; LevelDB RTTI; GNU ld groups + bench/test link order | partial |
| 2026-05-09 | `ctest test_zorkcoin` (same build) | — | **SEGFAULT** when running full 417-case suite; `test_zorkcoin --run_test=arith_uint256_tests/basics` passes | Treat as follow-up (compare `make check` under Autotools on same host); likely ordering/init, not link errors | no |

When Autotools **already fails** for an environment, CMake should fail for the same root cause; note that in the last column.
