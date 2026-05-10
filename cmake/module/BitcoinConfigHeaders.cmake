# Copyright (c) 2024-present The Zork Network developers
# Distributed under the MIT software license, see the accompanying
# file COPYING or https://opensource.org/license/mit.
#
# Standard header and libc symbol checks for bitcoin-config.h (split from
# BitcoinConfig.cmake for parity with Bitcoin Core's modular cmake layout).

include_guard(GLOBAL)

include(CheckIncludeFile)
include(CheckSymbolExists)
include(CheckCXXSourceCompiles)
include(CheckCXXCompilerFlag)
include(TestBigEndian)

#=============================
# Endianness
#=============================
test_big_endian(IS_BIG_ENDIAN)
if(IS_BIG_ENDIAN)
  set(WORDS_BIGENDIAN 1)
else()
  set(WORDS_BIGENDIAN 0)
endif()

#=============================
# Standard headers
#=============================
check_include_file("endian.h" HAVE_ENDIAN_H)
check_include_file("sys/endian.h" HAVE_SYS_ENDIAN_H)
check_include_file("byteswap.h" HAVE_BYTESWAP_H)
check_include_file("stdio.h" HAVE_STDIO_H)
check_include_file("stdlib.h" HAVE_STDLIB_H)
check_include_file("unistd.h" HAVE_UNISTD_H)
check_include_file("strings.h" HAVE_STRINGS_H)
check_include_file("sys/types.h" HAVE_SYS_TYPES_H)
check_include_file("sys/stat.h" HAVE_SYS_STAT_H)
check_include_file("sys/select.h" HAVE_SYS_SELECT_H)
check_include_file("sys/prctl.h" HAVE_SYS_PRCTL_H)
check_include_file("stdint.h" HAVE_STDINT_H)
check_include_file("string.h" HAVE_STRING_H)
check_include_file("dlfcn.h" HAVE_DLFCN_H)
check_include_file("inttypes.h" HAVE_INTTYPES_H)

#=============================
# libc symbols
#=============================
check_symbol_exists(strerror_r "string.h" HAVE_STRERROR_R)
check_symbol_exists(strnlen "string.h" HAVE_STRNLEN_DECL)
if(HAVE_STRNLEN_DECL)
  set(HAVE_DECL_STRNLEN 1)
else()
  set(HAVE_DECL_STRNLEN 0)
endif()
check_symbol_exists(daemon "unistd.h" HAVE_DECL_DAEMON)
check_symbol_exists(getifaddrs "ifaddrs.h" HAVE_DECL_GETIFADDRS)
check_symbol_exists(freeifaddrs "ifaddrs.h" HAVE_DECL_FREEIFADDRS)

if(HAVE_ENDIAN_H OR HAVE_SYS_ENDIAN_H)
  foreach(sym IN ITEMS
    le16toh
    le32toh
    le64toh
    htole16
    htole32
    htole64
    be16toh
    be32toh
    be64toh
    htobe16
    htobe32
    htobe64
  )
    string(TOUPPER "${sym}" usym)
    check_symbol_exists(${sym} "endian.h;stdint.h;sys/types.h" HAVE_DECL_${usym})
    if(NOT DEFINED HAVE_DECL_${usym})
      set(HAVE_DECL_${usym} 0)
    endif()
  endforeach()
else()
  foreach(usym IN ITEMS
    HAVE_DECL_LE16TOH
    HAVE_DECL_LE32TOH
    HAVE_DECL_LE64TOH
    HAVE_DECL_HTOLE16
    HAVE_DECL_HTOLE32
    HAVE_DECL_HTOLE64
    HAVE_DECL_BE16TOH
    HAVE_DECL_BE32TOH
    HAVE_DECL_BE64TOH
    HAVE_DECL_HTOBE16
    HAVE_DECL_HTOBE32
    HAVE_DECL_HTOBE64
  )
    set(${usym} 0)
  endforeach()
endif()

if(HAVE_BYTESWAP_H)
  check_symbol_exists(bswap_16 "byteswap.h" HAVE_DECL_BSWAP_16)
  check_symbol_exists(bswap_32 "byteswap.h" HAVE_DECL_BSWAP_32)
  check_symbol_exists(bswap_64 "byteswap.h" HAVE_DECL_BSWAP_64)
else()
  set(HAVE_DECL_BSWAP_16 0)
  set(HAVE_DECL_BSWAP_32 0)
  set(HAVE_DECL_BSWAP_64 0)
endif()
