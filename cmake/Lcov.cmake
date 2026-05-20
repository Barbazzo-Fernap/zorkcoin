# Copyright (c) 2024-present The Zork Network developers
# Distributed under the MIT software license, see the accompanying
# file COPYING or https://opensource.org/license/mit.
#
# Mirrors configure.ac lcov block: require tools and working --coverage.

if(NOT ENABLE_LCOV)
  return()
endif()

find_program(LCOV_EXECUTABLE lcov REQUIRED)
find_program(GENHTML_EXECUTABLE genhtml REQUIRED)
find_program(GCOV_EXECUTABLE gcov REQUIRED)

include(CheckCXXCompilerFlag)
check_cxx_compiler_flag(--coverage HAVE_CXX_FLAG_COVERAGE)
if(NOT HAVE_CXX_FLAG_COVERAGE)
  message(FATAL_ERROR "ENABLE_LCOV set but compiler does not accept --coverage.")
endif()

add_compile_options($<$<COMPILE_LANGUAGE:CXX>:--coverage>)
add_compile_options($<$<COMPILE_LANGUAGE:C>:--coverage>)
add_link_options($<$<COMPILE_LANGUAGE:CXX>:--coverage>)
add_link_options($<$<COMPILE_LANGUAGE:C>:--coverage>)

if(ENABLE_LCOV_BRANCH_COVERAGE)
  set(ZORKCOIN_LCOV_EXTRA_OPTS
    "--rc;lcov_branch_coverage=1"
    CACHE STRING "Extra lcov args when branch coverage is enabled."
  )
else()
  set(ZORKCOIN_LCOV_EXTRA_OPTS "" CACHE STRING "Extra lcov args.")
endif()
