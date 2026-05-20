# Copyright (c) 2024-present The Zork Network developers
# Distributed under the MIT software license, see the accompanying
# file COPYING or https://opensource.org/license/mit.

if(NOT ENABLE_TESTS AND NOT ENABLE_BENCH AND NOT ENABLE_FUZZ)
  return()
endif()

add_library(test_util STATIC
  blockfilter.cpp
  logging.cpp
  mining.cpp
  net.cpp
  setup_common.cpp
  str.cpp
  transaction_utils.cpp
  validation.cpp
  wallet.cpp
)
zorkcoin_target_common(test_util)
