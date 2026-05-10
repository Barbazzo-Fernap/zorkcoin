# Copyright (c) 2024-present The Zork Network developers
# Distributed under the MIT software license, see the accompanying
# file COPYING or https://opensource.org/license/mit.

add_library(bitcoin_crypto_base STATIC
  aes.cpp
  chacha_poly_aead.cpp
  chacha20.cpp
  hkdf_sha256_32.cpp
  hmac_sha256.cpp
  hmac_sha512.cpp
  poly1305.cpp
  ripemd160.cpp
  kheavyhash.cpp
  sha1.cpp
  sha256.cpp
  sha3.cpp
  sha512.cpp
  siphash.cpp
  ../libmw/src/crypto/Hasher.cpp
)
zorkcoin_target_common(bitcoin_crypto_base)
target_link_libraries(bitcoin_crypto_base PUBLIC OpenSSL::Crypto)
if(ENABLE_ASM)
  target_sources(bitcoin_crypto_base PRIVATE sha256_sse4.cpp)
endif()
if(ENABLE_SSE41)
  add_library(bitcoin_crypto_sse41 STATIC sha256_sse41.cpp)
  zorkcoin_target_common(bitcoin_crypto_sse41)
  target_compile_options(bitcoin_crypto_sse41 PRIVATE -msse4.1)
  target_compile_definitions(bitcoin_crypto_sse41 PRIVATE ENABLE_SSE41)
endif()
if(ENABLE_AVX2)
  add_library(bitcoin_crypto_avx2 STATIC sha256_avx2.cpp)
  zorkcoin_target_common(bitcoin_crypto_avx2)
  target_compile_options(bitcoin_crypto_avx2 PRIVATE -mavx -mavx2)
  target_compile_definitions(bitcoin_crypto_avx2 PRIVATE ENABLE_AVX2)
endif()
if(ENABLE_SHANI)
  add_library(bitcoin_crypto_shani STATIC sha256_shani.cpp)
  zorkcoin_target_common(bitcoin_crypto_shani)
  target_compile_options(bitcoin_crypto_shani PRIVATE -msse4 -msha)
  target_compile_definitions(bitcoin_crypto_shani PRIVATE ENABLE_SHANI)
endif()

set(_crypto_libs bitcoin_crypto_base)
if(ENABLE_SSE41)
  list(APPEND _crypto_libs bitcoin_crypto_sse41)
endif()
if(ENABLE_AVX2)
  list(APPEND _crypto_libs bitcoin_crypto_avx2)
endif()
if(ENABLE_SHANI)
  list(APPEND _crypto_libs bitcoin_crypto_shani)
endif()
set(BITCOIN_CRYPTO_LIBS "${_crypto_libs}" PARENT_SCOPE)
