# Autotools vs CMake: build surfaces and gaps

This document enumerates what the **GNU Autotools** stack (`configure.ac`, `Makefile.am`, generated `configure`) can build and configure, what **CMake** can build and configure in this repository, and where CMake is **not yet equivalent**. It is descriptive; for day-to-day CMake usage see [build-cmake.md](build-cmake.md).

---

## 1. Autotools build system

### 1.1 Typical invocation

```text
./autogen.sh
./configure [options…] [VAR=value…]
make -j"$(nproc)"
make check          # optional: unit tests
```

Cross-compilation and `depends/` builds use additional environment variables and may invoke `configure` with a host triplet; see `depends/` and `doc/build-*.md` as applicable.

### 1.2 Environment / `configure`-time variables (representative)

| Variable | Role |
|----------|------|
| `CC`, `CXX` | C and C++ compilers |
| `CFLAGS`, `CXXFLAGS`, `CPPFLAGS`, `LDFLAGS` | Compiler and linker flags (optimization, debug, paths) |
| `PKG_CONFIG_PATH` | Non-default locations for `.pc` files |
| `BDB_CFLAGS`, `BDB_LIBS` | Override Berkeley DB detection (`AC_ARG_VAR` in `build-aux/m4/bitcoin_find_bdb48.m4`) |
| `PYTHON`, `PYTHONPATH` | Python for tests / tooling |
| `ARFLAGS` | Archiver flags (default `cr` if unset) |

Autotools does **not** use `CMAKE_BUILD_TYPE`; optimization and debug behavior come from `CFLAGS`/`CXXFLAGS` and flags added by `--enable-debug`, `--enable-hardening`, LTO, sanitizers, etc.

### 1.3 `configure` options (`AC_ARG_ENABLE` / `AC_ARG_WITH`)

The following are derived from [`configure.ac`](../configure.ac) and related `.m4` macros. Defaults are the upstream-style defaults for this tree (see `configure --help` for the authoritative list on your checkout).

| Option | Kind | Purpose |
|--------|------|---------|
| `--enable-c++17` | enable | Use C++17; default off (C++14) unless fuzz forces C++17 |
| `--disable-wallet` | enable | Disable wallet code and BDB/SQLite wallet checks |
| `--with-sqlite=yes\|no\|auto` | with | SQLite wallet support |
| `--with-miniupnpc` / implicit auto | with | UPnP / miniupnpc |
| `--enable-upnp-default` | enable | UPnP on at runtime if support built |
| `--disable-tests` | enable | Do not build/run unit test harness |
| `--disable-gui-tests` | enable | Do not build Qt unit tests when GUI+tests enabled |
| `--disable-bench` | enable | Do not build benchmarks |
| `--enable-extended-functional-tests` | enable | Expensive functional tests with lcov workflow |
| `--enable-asert-regtest` | enable | ASERT regtest chainparams (specialized testing) |
| `--enable-fuzz` | enable | **Fuzz-only build**: disables daemon, Qt, utils, wallet, bench, ZMQ, UPnP, normal libs |
| `--with-qrencode` | with | QR code support in Qt (auto if Qt on) |
| `--disable-hardening` | enable | Disable hardening flags when possible |
| `--enable-reduce-exports` | enable | Reduce exported symbols |
| `--disable-ccache` | enable | Do not use `ccache` if found |
| `--enable-suppress-external-warnings` | enable | Map some `-I` to `-isystem` (e.g. Qt) |
| `--enable-lcov` | enable | Coverage instrumentation |
| `--enable-lcov-branch-coverage` | enable | Branch coverage for lcov |
| `--disable-glibc-back-compat` | enable | glibc ABI compatibility wrappers |
| `--enable-threadlocal` / auto | enable | `thread_local` in debug logs where safe |
| `--disable-asm` | enable | Disable assembly / intrinsics path for crypto (with runtime SIMD probes when asm on) |
| `--with-system-univalue` | with | Link system UniValue instead of bundled |
| `--disable-zmq` | enable | Disable ZMQ |
| `--with-libmultiprocess=yes\|no\|auto` | with | libmultiprocess |
| `--with-mpgen=…` | with | Codegen tool prefix for cross-builds |
| `--enable-multiprocess` | enable | Extra `zorkcoin-node` / `zorkcoin-gui` style targets (experimental) |
| `--enable-sse2` | enable | SSE2 in scrypt-related code |
| `--disable-man` | enable | Do not install man pages |
| `--enable-debug` | enable | Debug-oriented flags and macros |
| `--with-sanitizers=…` | with | Comma-separated sanitizers |
| `--enable-gprof` | enable | gprof (conflicts with some hardening) |
| `--enable-determinism` | enable | More deterministic build flags |
| `--enable-werror` | enable | Warnings as errors (where applied) |
| `--with-utils=yes\|no` | with | Umbrella for CLI / TX / wallet tool |
| `--enable-util-cli` | enable | Build `zorkcoin-cli` (default follows `--with-utils`) |
| `--enable-util-tx` | enable | Build `zorkcoin-tx` |
| `--enable-util-wallet` | enable | Build `zorkcoin-wallet` |
| `--with-libs=yes\|no` | with | Build `libbitcoinconsensus` |
| `--with-daemon=yes\|no` | with | Build `zorkcoind` |
| `--with-incompatible-bdb` | with | Allow Berkeley DB other than 4.8 (see `bitcoin_find_bdb48.m4`) |
| Boost.Process | with | Opt-in via m4 (`with_boost_process` / `AX_BOOST_PROCESS`) |

GUI is initialized via **`BITCOIN_QT_INIT` / `BITCOIN_QT_CONFIGURE`** when **not** in fuzz mode (exact `--with-gui` / Qt version knobs are in the Qt m4 stack; summary line is printed as `with gui / qt = …` at end of configure).

### 1.4 “Build types” under Autotools

Autotools does not name builds `Debug`/`Release` like CMake. Common **effective** build profiles:

| Profile | Typical configuration |
|---------|------------------------|
| **Default / “release”** | `./configure` with default flags; packagers often pass `CXXFLAGS` for `-O2` or distro policy |
| **Debug** | `--enable-debug` (and often custom `CXXFLAGS`) |
| **Coverage** | `--enable-lcov` (+ optional branch coverage) |
| **Sanitizer** | `--with-sanitizers=address,undefined,…` |
| **Profiling** | `--enable-gprof` (usually `--disable-hardening` compatibility) |
| **Fuzz** | `--enable-fuzz` (only fuzz binaries and their dependencies) |
| **Minimal targets** | Combine `--without-daemon`, `--without-gui`, `--disable-tests`, etc.; configure errors if **no** targets remain |

### 1.5 Artifacts Autotools normally produces

When enabled by the flags above, the tree can build (non-exhaustive; see `src/Makefile.am`):

- **`zorkcoind`** (daemon)
- **`zorkcoin-cli`**, **`zorkcoin-tx`**, **`zorkcoin-wallet`**
- **`zorkcoin-qt`** (full Qt GUI per `Makefile.qt.include` when Qt enabled)
- **`libbitcoinconsensus`** (shared library)
- **Unit test binary** (`test_zorkcoin` / test driver as wired in `Makefile.test.include`)
- **Benchmark binary** (`bench_zorkcoin`)
- **Many fuzz executables** (`Makefile.test_fuzz.include` / fuzz targets)
- **`genesis_mineinfo`** (contrib helper when built)
- **Qt test binary** when GUI tests enabled
- **Man pages** / install layout via `make install` when `ENABLE_MAN`

Platform-specific: Windows resource compilation, NSIS hints, etc., are handled in `configure.ac` / Makefiles for MinGW.

---

## 2. CMake build system

### 2.1 Typical invocation

```text
cmake -S . -B build -DCMAKE_BUILD_TYPE=Release
cmake --build build -j"$(nproc)"
cd build && ctest --output-on-failure
```

### 2.2 Multi-configuration / build type

On single-configuration generators (Unix Makefiles, Ninja), CMake uses:

| `CMAKE_BUILD_TYPE` | Typical use |
|--------------------|-------------|
| `Release` | Optimized builds |
| `Debug` | Debug symbols, less optimization |
| `RelWithDebInfo` | Optimized + debug info |
| `MinSizeRel` | Size-optimized |

`CMAKE_BUILD_TYPE` is **orthogonal** to feature options below (except where an option like `ENABLE_DEBUG` adds extra defines/flags in this project).

### 2.3 Cache options ([`cmake/Options.cmake`](../cmake/Options.cmake))

CMake options are spelled as cache variables (boolean `option()` or `STRING` caches). Representative mapping from Autotools names is already in [build-cmake.md](build-cmake.md#configure-flags-cheat-sheet-representative).

| CMake variable | Notes |
|----------------|--------|
| `ENABLE_CXX17` | C++ standard bump |
| `ENABLE_WALLET`, `WITH_SQLITE` | Wallet + SQLite tri-state |
| `WITH_MINIUPNPC`, `ENABLE_UPNP_DEFAULT` | UPnP |
| `ENABLE_TESTS`, `ENABLE_GUI_TESTS`, `ENABLE_BENCH` | Tests and bench |
| `ENABLE_EXTENDED_FUNCTIONAL_TESTS` | Functional / lcov-related intent |
| `ENABLE_ASERT_REGTEST` | ASERT regtest |
| `ENABLE_FUZZ` | Forces off many other targets (mirrors configure) |
| `WITH_GUI`, `WITH_QRENCODE` | Qt and QR |
| `ENABLE_HARDENING`, `ENABLE_REDUCE_EXPORTS`, `ENABLE_CCACHE`, `ENABLE_SUPPRESS_EXTERNAL_WARNINGS` | Toolchain / hygiene |
| `ENABLE_DEBUG`, `WITH_SANITIZERS`, `ENABLE_GPROF`, `ENABLE_DETERMINISM`, `ENABLE_WERROR` | Debug / sanitize / profile |
| `ENABLE_LCOV`, `ENABLE_LCOV_BRANCH_COVERAGE` | Coverage |
| `ENABLE_GLIBC_BACK_COMPAT`, `ENABLE_THREADLOCAL`, `ENABLE_ASM` | Portability / intrinsics |
| `WITH_SYSTEM_UNIVALUE`, `ENABLE_ZMQ` | Dependencies / ZMQ |
| `WITH_LIBMULTIPROCESS`, `WITH_MPGEN`, `ENABLE_MULTIPROCESS` | Multiprocess |
| `ENABLE_SSE2`, `ENABLE_MAN` | Scrypt SSE2; man install intent |
| `WITH_UTILS`, `ENABLE_UTIL_CLI`, `ENABLE_UTIL_TX`, `ENABLE_UTIL_WALLET` | Utilities |
| `WITH_LIBS`, `WITH_DAEMON` | Consensus library and daemon |
| `WITH_INCOMPATIBLE_BDB`, `WITH_BOOST_PROCESS` | BDB / Boost.Process |
| `BDB_CFLAGS`, `BDB_LIBS` | Override BDB |

### 2.4 Presets

[`CMakePresets.json`](../CMakePresets.json) defines configure presets (e.g. `release`, `debug`, `no-wallet`, `fuzz`) and build presets (all targets, `zorkcoind` only, tests, bench). These are convenience bundles of the cache variables above.

### 2.5 Artifacts CMake currently aims to produce

- **`zorkcoind`**, **`zorkcoin-cli`**, **`zorkcoin-tx`**, **`zorkcoin-wallet`** (when respective flags on)
- **`libbitcoinconsensus`** + **`install()`** for the library and header (under `WITH_LIBS` and not fuzz)
- **`test_zorkcoin`**, **`bench_zorkcoin`**
- **`genesis_mineinfo`**
- **`zorkcoin-qt`** / **`zorkcoin-gui`** — full Qt stack per [`src/qt/CMakeLists.txt`](../src/qt/CMakeLists.txt) (see **§3.2**); GUI tests when `ENABLE_GUI_TESTS` (§3.3)
- **Fuzz executables** — generated via [`cmake/generated/FuzzTargets.cmake`](../cmake/generated/FuzzTargets.cmake); **all targets should build** except the documented **`fuzz_cuckoocache`** / GCC issue (**§3.1**, **§3.11**)
- **Multiprocess** targets when `BUILD_MULTIPROCESS` / related options align with [`src/CMakeLists.txt`](../src/CMakeLists.txt)

Embedded **`secp256k1-zkp`** uses `ExternalProject`; **UniValue** is embedded or system via `WITH_SYSTEM_UNIVALUE`; **LevelDB** / **crc32c** are `add_subdirectory` vendored builds.

---

## 3. Gaps: CMake relative to Autotools

### 3.1 Fuzz builds

- **Autotools**: full set of fuzz binaries wired from `Makefile.test_fuzz.include` with include paths and `LDADD` consistent with the rest of the tree.
- **CMake**: fuzz targets are generated into [`cmake/generated/FuzzTargets.cmake`](../cmake/generated/FuzzTargets.cmake); `test_fuzz` uses `PROVIDE_MAIN_FUNCTION`, includes are **PUBLIC**, and the link line matches `FUZZ_SUITE_LD_COMMON` with GNU ld `--start-group` / `--end-group` via [`zorkcoin_fuzz_executable_link`](../src/test/fuzz/CMakeLists.txt). **One known compile failure** (`fuzz_cuckoocache`, `std::vector<bool>` / `std::swap`) reproduces under **both** systems on GCC 13—see **§3.11**.

### 3.2 Qt / GUI

- **Autotools**: full **`zorkcoin-qt`** (sources, moc/uic/rcc, translations, `Makefile.qt.include`).
- **CMake**: [`src/qt/CMakeLists.txt`](../src/qt/CMakeLists.txt) builds `bitcoin_qt_static` and `zorkcoin-qt` from the same source set (forms, locale `.qm` via `qt5_add_translation`, resources, wallet/Windows/macOS conditional sources). `USE_QRCODE` / `USE_DBUS` are set in [`cmake/Dependencies.cmake`](../cmake/Dependencies.cmake) before `bitcoin-config.h` is generated. Shared Qt: [`QT_PLATFORM_MACROS`](../cmake/bitcoin-config.h.cmake.in) stays empty so `#if defined(QT_STATICPLUGIN)` in `bitcoin.cpp` does not pull static plugins.

### 3.3 Qt unit tests (`ENABLE_GUI_TESTS`)

- **Autotools**: `--disable-gui-tests` and conditional Qt test binary.
- **CMake**: when `ENABLE_TESTS` and `ENABLE_GUI_TESTS` are on and Qt is enabled, [`test_zorkcoin-qt`](../src/qt/CMakeLists.txt) is built and registered with CTest (`add_test`).

### 3.4 Install surface

- **Autotools**: `make install` installs binaries, `libbitcoinconsensus`, man pages (when enabled), etc., per Automake rules.
- **CMake**: [`src/CMakeLists.txt`](../src/CMakeLists.txt) installs the same class of shipped programs (daemon, utils, Qt, multiprocess GUI when built) plus `genesis_mineinfo`, and `libbitcoinconsensus` when enabled. `install(... OPTIONAL)` skips binaries/libraries that were not built yet (partial trees); the project requires **CMake 3.21+** for this reason.

### 3.5 Man pages (`ENABLE_MAN`)

- **Autotools**: `AM_CONDITIONAL` and `doc/man/Makefile.am`.
- **CMake**: when `ENABLE_MAN` is on, [`src/CMakeLists.txt`](../src/CMakeLists.txt) installs the matching `doc/man/*.1` files for targets that were configured to build (files may be installed even if a given binary was not built in a partial tree—same as man pages being present in the repo).

### 3.6 Extended functional / lcov workflow

- **Autotools**: `--enable-extended-functional-tests`, `--enable-lcov`, branch coverage integrate with the existing test/Makefile and CI assumptions.
- **CMake**: [`cmake/Lcov.cmake`](../cmake/Lcov.cmake) requires `lcov`, `genhtml`, and `gcov` when `ENABLE_LCOV=ON`, adds `--coverage` to compile and link. `ENABLE_LCOV_BRANCH_COVERAGE` sets `ZORKCOIN_LCOV_EXTRA_OPTS` for `lcov_branch_coverage=1`. Root [`CMakeLists.txt`](../CMakeLists.txt) defines target **`functional-tests`** (runs `test/functional/test_runner.py` with `TIMEOUT=15`; adds `--extended` when `ENABLE_EXTENDED_FUNCTIONAL_TESTS=ON`).

### 3.7 Platform-specific packaging

- **Autotools**: `configure.ac` contains substantial **MinGW** / **Darwin** branching (windres, NSIS, subsystem flags, etc.).
- **CMake**: [`src/qt/CMakeLists.txt`](../src/qt/CMakeLists.txt) compiles `bitcoin-qt-res.rc` on Windows, adds `-mwindows` for **MinGW**, and builds Objective-C++ (`.mm`) sources on **Apple**. NSIS / full installer parity is still **not** replicated.

### 3.8 Maintainer / developer quality-of-life

- **Autotools**: `AM_MAINTAINER_MODE`, `AM_SILENT_RULES`, `V=1` verbose make.
- **CMake**: `cmake --build … -v`; no direct equivalent of maintainer-mode regeneration hooks in CMake.

### 3.9 Hardening / LTO / exact flag parity

- Both systems try to support hardening, sanitizers, and Werror, but **the exact flag sequences** differ (CMake uses its own `CMAKE_*` flags and custom options). Bit-identical artifacts vs Autotools are **not** promised.

### 3.10 Summary table

| Area | Autotools | CMake |
|------|-----------|--------|
| Default full node + utils + tests + bench | Yes | Yes |
| Fuzz-only mode | Yes | Yes (same **cuckoocache** compile issue on GCC 13—§3.11) |
| Full Qt GUI | Yes | Yes (full `libbitcoinqt` stack) |
| Qt tests | Yes | Yes (`test_zorkcoin-qt` + CTest when options on) |
| Full `make install` | Yes | Yes (`install(... OPTIONAL)` skips missing built artifacts) |
| Man pages | Yes | Yes when `ENABLE_MAN` |
| Windows packaging depth | Extensive in configure | RC + MinGW subsystem; NSIS not equivalent |
| `CMAKE_BUILD_TYPE` | N/A (use CXXFLAGS) | Debug/Release/… |

### 3.11 CMake parity verification — build failures (transient / shared with Autotools)

| Date (UTC) | Symptom | CMake reproduce | Autotools reproduce | Notes |
|------------|---------|----------------|---------------------|-------|
| 2026-05-10 | `fuzz_cuckoocache` fails to compile: `std::swap(std::vector<bool>::reference, bool&)` in `cuckoocache.h` | `cmake -S . -B build -DCMAKE_BUILD_TYPE=Release -DENABLE_FUZZ=ON -DENABLE_TESTS=OFF -DENABLE_BENCH=OFF && cmake --build build --target fuzz_cuckoocache` | `./configure --enable-fuzz --enable-tests --disable-bench --without-gui && make -C src test/fuzz/cuckoocache` | **Same error** on GCC 13; not CMake-specific. |

---

## Maintenance

When adding a new **`AC_ARG_ENABLE` / `AC_ARG_WITH`** to `configure.ac`, update [`cmake/Options.cmake`](../cmake/Options.cmake) and this document if CMake is expected to track it; when CMake gains parity for a gap above, shrink the corresponding subsection in **§3**.
