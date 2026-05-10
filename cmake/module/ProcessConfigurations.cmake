# Copyright (c) 2024-present The Zork Network developers
# Distributed under the MIT software license, see the accompanying
# file COPYING or https://opensource.org/license/mit.
#
# Mirrors Bitcoin Core's include chain: root CMakeLists includes ProcessConfigurations,
# which pulls in TryAppendCXXFlags. Zorkcoin keeps NDEBUG / flag defaults in the top-level
# CMakeLists.txt (CMake 3.16 floor); upstream's full ProcessConfigurations logic can be
# merged incrementally when raising the minimum CMake version.

include_guard(GLOBAL)

include(TryAppendCXXFlags)
