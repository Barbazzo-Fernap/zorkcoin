# Copyright (c) 2024-present The Zork Network developers
# Distributed under the MIT software license, see the accompanying
# file COPYING or https://opensource.org/license/mit.

# build.h is generated in the parent src/ tree (see src/CMakeLists.txt).
set(_build_h ${CMAKE_BINARY_DIR}/src/obj/build.h)
set_source_files_properties(${_build_h} PROPERTIES GENERATED TRUE)

add_library(bitcoin_util STATIC
  ../support/lockedpool.cpp
  ../chainparamsbase.cpp
  ../clientversion.cpp
  ../compat/glibc_sanity.cpp
  ../compat/glibcxx_sanity.cpp
  ../compat/strnlen.cpp
  ../fs.cpp
  ../interfaces/handler.cpp
  ../logging.cpp
  ../random.cpp
  ../randomenv.cpp
  ../rpc/request.cpp
  ../support/cleanse.cpp
  ../sync.cpp
  ../threadinterrupt.cpp
  ../util/asmap.cpp
  ../util/bip32.cpp
  ../util/bytevectorhash.cpp
  ../util/error.cpp
  ../util/fees.cpp
  ../util/system.cpp
  ../util/message.cpp
  ../util/moneystr.cpp
  ../util/rbf.cpp
  ../util/settings.cpp
  ../util/threadnames.cpp
  ../util/spanparsing.cpp
  ../util/serfloat.cpp
  ../util/strencodings.cpp
  ../util/string.cpp
  ../util/time.cpp
  ${_build_h}
)
zorkcoin_target_common(bitcoin_util)
target_include_directories(bitcoin_util PRIVATE ${CMAKE_BINARY_DIR}/src/obj)
add_dependencies(bitcoin_util gen_build_header)
if(NOT WIN32)
  target_sources(bitcoin_util PRIVATE ../util/url.cpp)
endif()
if(ENABLE_GLIBC_BACK_COMPAT)
  target_sources(bitcoin_util PRIVATE ../compat/glibc_compat.cpp)
endif()
