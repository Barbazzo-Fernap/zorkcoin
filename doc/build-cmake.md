# Building with CMake (Zork Network Node)

This tree supports an experimental **CMake** build intended to mirror the Autotools defaults in `configure.ac` and `src/Makefile.am`. Autotools remain the primary path until parity is fully signed off.

For a **systematic list of Autotools vs CMake options and known gaps**, see [build-autotools-vs-cmake.md](build-autotools-vs-cmake.md).

## Quick start

```bash
cmake -S . -B build -DCMAKE_BUILD_TYPE=Release \
  -DENABLE_TESTS=ON -DENABLE_BENCH=ON
cmake --build build -j$(nproc)
cd build && ctest --output-on-failure
```

Executables are written under `build/<preset>/src/` when using presets (and `…/src/bench/`, `…/src/test/` where applicable). `compile_commands.json` is emitted when `-DCMAKE_EXPORT_COMPILE_COMMANDS=ON`.

## VS Code and Cursor (CMake Tools)

The [CMake Tools](https://github.com/microsoft/vscode-cmake-tools) extension (`ms-vscode.cmake-tools`) drives configure/build/test from `CMakePresets.json`.

1. Install the recommended extensions (`.vscode/extensions.json` prompts on folder open).
2. Set **CMake: Select Configure Preset** to the build you want (default in `.vscode/settings.json` is `release`).
3. Set **CMake: Select Build Preset** for common targets:
   - **All targets** — full tree (daemon, utils, tests, bench).
   - **zorkcoind only** — incremental work on the daemon.
   - **Unit test binary** / **Benchmarks** — focused rebuilds.
4. **CMake: Configure**, then **CMake: Build** (status bar or Command Palette).
5. **CMake: Select Test Preset** then **CMake: Run Tests** for CTest (or use the Test Explorer when enabled).

**Clean:** the extension’s palette command **CMake: Clean** always works. The built-in generator target is normally named `clean`, but CMake Tools often does not list it—use target **`ide-clean`** instead (**CMake: Build Target** → `ide-clean`), which runs the same `cmake --build … --target clean` step.

`cmake.useCMakePresets` is `always` so the extension does not fight manual `-B` paths; the preset’s `binaryDir` selects `build/<presetName>/`. A root `compile_commands.json` is produced for clangd / C++ extension via `cmake.copyCompileCommands`.

**Debug:** use **Run and Debug** with **Debug: active CMake launch target** — pick the launch target in the CMake sidebar (e.g. `zorkcoind`) first; `program` resolves to `${command:cmake.launchTargetPath}`.

Personal overrides belong in `CMakeUserPresets.json` (gitignored), not in the shared `CMakePresets.json`.

## Autotools → CMake mapping

| Autotools / make | CMake |
|------------------|--------|
| `./configure CPPFLAGS=… CXXFLAGS=…` | Pass `-DCMAKE_CXX_FLAGS=…` and/or per-target defines; prefer matching `CMAKE_BUILD_TYPE` to Autotools optimization intent. |
| `make -jN` | `cmake --build build -jN` |
| `make V=1` | `cmake --build build -v` |
| `make check` (unit tests) | `cd build && ctest` (or run `src/test/test_zorkcoin` manually). |
| `DESTDIR=/tmp/stage make install` | `cmake --build build` (full tree recommended), then `DESTDIR=/tmp/stage cmake --install build --prefix /usr/local`. `install(... OPTIONAL)` installs only artifacts that were built (partial trees are OK; requires CMake **3.21+**, the project minimum). |
| Recursive `make -C src/secp256k1-zkp` | Handled by `ExternalProject_Add` + `cmake/secp256k1_configure.sh` (out-of-tree configure; `make distclean` in the source tree if an old in-tree `config.status` exists). |
| Embedded LevelDB / crc32c | `add_subdirectory(src/crc32c)` and `add_subdirectory(src/leveldb)` with `LEVELDB_BUNDLED_CRC32C=ON`. |

Options live in `cmake/Options.cmake` (cache variables mirror many `AC_ARG_ENABLE` / `AC_ARG_WITH` switches). `bitcoin-config.h` is generated from `cmake/bitcoin-config.h.cmake.in` into `build/src/config/bitcoin-config.h`.

### Configure flags cheat sheet (representative)

| configure.ac | CMake cache (see `cmake/Options.cmake`) |
|--------------|------------------------------------------|
| `--disable-wallet` | `-DENABLE_WALLET=OFF` |
| `--without-gui` / `--with-gui=qt5` | `-DWITH_GUI=no` / `qt5` |
| `--disable-zmq` | `-DENABLE_ZMQ=OFF` |
| `--disable-tests` | `-DENABLE_TESTS=OFF` |
| `--disable-bench` | `-DENABLE_BENCH=OFF` |
| `--enable-fuzz` | `-DENABLE_FUZZ=ON` (forces other main targets off, like configure) |
| `--enable-debug` | `-DENABLE_DEBUG=ON` |
| `--enable-c++17` | `-DENABLE_CXX17=ON` |
| `--with-system-univalue` | `-DWITH_SYSTEM_UNIVALUE=ON` |

## Subprojects

- **secp256k1-zkp**: Built via `ExternalProject` with the same `configure` arguments as `configure.ac` (`ac_configure_args` around `AC_CONFIG_SUBDIRS`), plus `--disable-tests` / `--disable-exhaustive-tests` so the static library build does not link internal OpenSSL-based tests.
- **UniValue**: Either embedded static target (`univalue`) or `pkg-config libunivalue` when `-DWITH_SYSTEM_UNIVALUE=ON`.
- **LevelDB / crc32c**: Vendored CMake projects; LevelDB must keep RTTI enabled where the node subclasses `leveldb::Logger` (`CBitcoinLevelDBLogger`).

## Static linking and GNU `ld`

On Linux, `libbitcoin_*` archives have circular references (e.g. `init` ↔ wallet, server ↔ ZMQ / libmw). The daemon link uses `-Wl,--start-group` / `-Wl,--end-group` around the static library cluster. The **bench** binary follows `src/Makefile.bench.include` order (with `test_util` inside the group). **Tests** follow `Makefile.test.include` order.

## Troubleshooting

- **pkg-config**: Set `PKG_CONFIG_PATH` if dependencies are in a non-standard prefix; use `CMAKE_PREFIX_PATH` for CMake `find_package` (e.g. Qt).
- **Qt**: Full GUI is built from [`src/qt/CMakeLists.txt`](../src/qt/CMakeLists.txt) (forms, translations, resources). With `ENABLE_TESTS` and `ENABLE_GUI_TESTS`, `test_zorkcoin-qt` is built and registered with CTest.
- **Coverage**: `-DENABLE_LCOV=ON` requires `lcov`, `genhtml`, and `gcov` on `PATH`. `-DENABLE_LCOV_BRANCH_COVERAGE=ON` sets branch coverage for `lcov` via `ZORKCOIN_LCOV_EXTRA_OPTS`.
- **Functional tests**: Target **`functional-tests`** runs `test/functional/test_runner.py` with `TIMEOUT=15`; pass `-DENABLE_EXTENDED_FUNCTIONAL_TESTS=ON` to add `--extended` at configure time.
- **Stale secp in-tree configure**: If `src/secp256k1-zkp/configure` complains the source directory is already configured, run `make -C src/secp256k1-zkp distclean` or let `cmake/secp256k1_configure.sh` do it when `config.status` is present.

## Validation checklist

Use `doc/cmake-parity-log.md` to record matrix rows (Autotools vs CMake): configure summary, first hard error if any, binary list, and optional hashes. Minimum rows should mirror `ci/test/00_setup_env_*.sh` `BITCOIN_CONFIG` strings translated to equivalent `-D` flags.

## Presets

See `CMakePresets.json`: configure presets include **release** (Unix Makefiles, full tree), **release-ninja**, **release-daemon** (no tests/bench), **debug**, **ci-smoke**, **no-wallet**, and **fuzz**. Build presets add **zorkcoind only**, **CLI + TX + wallet tool**, **Unit test binary**, and **Benchmarks**. Test presets wire **CMake: Run Tests** to CTest for `release`, `debug`, and `no-wallet`.
