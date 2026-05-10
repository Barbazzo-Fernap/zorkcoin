#!/usr/bin/env bash
# Optional CMake CI smoke build (parallel to Autotools in ci/test_run_all.sh).
set -euo pipefail
export LC_ALL=C.UTF-8

ROOT="$(dirname "$0")/.."
BUILD_DIR="${CMAKE_BUILD_DIR:-${ROOT}/build-cmake-ci}"

cmake -S "${ROOT}" -B "${BUILD_DIR}" \
  -DCMAKE_BUILD_TYPE=Release \
  -DENABLE_TESTS=ON \
  -DENABLE_BENCH=ON \
  -DENABLE_FUZZ=OFF \
  -DCMAKE_EXPORT_COMPILE_COMMANDS=ON

cmake --build "${BUILD_DIR}" -j"$(getconf _NPROCESSORS_ONLN 2>/dev/null || echo 4)"

cd "${BUILD_DIR}"
ctest --output-on-failure -j"$(getconf _NPROCESSORS_ONLN 2>/dev/null || echo 4)"
