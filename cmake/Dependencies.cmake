# Copyright (c) 2024-present The Zork Network developers
# Distributed under the MIT software license, see the accompanying
# file COPYING or https://opensource.org/license/mit.

#=============================
# Required packages
#=============================
include(CheckIncludeFile)

find_package(Python3 COMPONENTS Interpreter REQUIRED)
find_package(PkgConfig REQUIRED)
find_package(Threads REQUIRED)

set(Boost_USE_STATIC_LIBS OFF)
set(Boost_USE_MULTITHREADED ON)
find_package(Boost 1.58 REQUIRED COMPONENTS system filesystem thread)

if(WITH_BOOST_PROCESS)
  find_package(Boost REQUIRED COMPONENTS process)
endif()

find_package(OpenSSL REQUIRED)
find_package(fmt REQUIRED)

#=============================
# libevent
#=============================
pkg_check_modules(libevent IMPORTED_TARGET libevent>=2.0.21)
if(NOT libevent_FOUND)
  message(FATAL_ERROR "libevent >= 2.0.21 not found (pkg-config)")
endif()
if(NOT WIN32)
  pkg_check_modules(libevent_pthreads IMPORTED_TARGET libevent_pthreads>=2.0.21)
  if(NOT libevent_pthreads_FOUND)
    message(FATAL_ERROR "libevent_pthreads not found")
  endif()
endif()

#=============================
# ZeroMQ
#=============================
set(ENABLE_ZMQ_VALUE 0)
if(ENABLE_ZMQ)
  pkg_check_modules(libzmq IMPORTED_TARGET libzmq>=4)
  if(libzmq_FOUND)
    set(ENABLE_ZMQ_VALUE 1)
  else()
    message(WARNING "libzmq not found; disabling ZMQ")
  endif()
endif()

#=============================
# Wallet (Berkeley DB and SQLite)
#=============================
if(ENABLE_WALLET)
  if(BDB_LIBS AND BDB_CFLAGS)
    separate_arguments(BDB_CFLAGS_LIST NATIVE_COMMAND "${BDB_CFLAGS}")
  else()
    set(BDB_LIBS "db_cxx")
    set(BDB_CFLAGS_LIST "")
  endif()
  if(WITH_SQLITE STREQUAL "no")
    set(USE_SQLITE 0)
  else()
    pkg_check_modules(sqlite3 IMPORTED_TARGET sqlite3>=3.7.17)
    if(sqlite3_FOUND)
      set(USE_SQLITE 1)
    else()
      if(WITH_SQLITE STREQUAL "yes")
        message(FATAL_ERROR "SQLite requested but not found")
      endif()
      set(USE_SQLITE 0)
    endif()
  endif()
else()
  set(USE_SQLITE 0)
endif()

#=============================
# miniupnpc
#=============================
set(HAVE_MINIUPNPC 0)
if(NOT WITH_MINIUPNPC STREQUAL "no")
  check_include_file("miniupnpc/miniwget.h" HAVE_MINIUPNPC_MINIWGET_H)
  check_include_file("miniupnpc/miniupnpc.h" HAVE_MINIUPNPC_MINIUPNPC_H)
  check_include_file("miniupnpc/upnpcommands.h" HAVE_MINIUPNPC_UPNPCOMMANDS_H)
  check_include_file("miniupnpc/upnperrors.h" HAVE_MINIUPNPC_UPNPERRORS_H)
  if(HAVE_MINIUPNPC_MINIUPNPC_H)
    pkg_check_modules(miniupnpc IMPORTED_TARGET miniupnpc)
    if(miniupnpc_FOUND)
      set(HAVE_MINIUPNPC 1)
      if(ENABLE_UPNP_DEFAULT)
        set(USE_UPNP_LINE "#define USE_UPNP 1")
      else()
        set(USE_UPNP_LINE "#define USE_UPNP 0")
      endif()
    endif()
  endif()
endif()
if(NOT HAVE_MINIUPNPC)
  set(USE_UPNP_LINE "/* #undef USE_UPNP */")
endif()

#=============================
# UniValue
#=============================
if(WITH_SYSTEM_UNIVALUE)
  pkg_check_modules(libunivalue IMPORTED_TARGET REQUIRED libunivalue>=1.0.4)
  set(EMBEDDED_UNIVALUE OFF)
else()
  set(EMBEDDED_UNIVALUE ON)
endif()

#=============================
# Multiprocess (optional)
#=============================
set(BUILD_MULTIPROCESS OFF)
if(ENABLE_MULTIPROCESS)
  pkg_check_modules(libmultiprocess libmultiprocess)
  if(libmultiprocess_FOUND)
    set(BUILD_MULTIPROCESS ON)
  else()
    message(FATAL_ERROR "ENABLE_MULTIPROCESS requires libmultiprocess")
  endif()
endif()

#=============================
# Qt (bitcoin-config.h: USE_DBUS, USE_QRCODE) — must run before bitcoin-config.h configure_file
#=============================
if(NOT DEFINED USE_DBUS)
  set(USE_DBUS 0)
endif()
if(NOT DEFINED USE_QRCODE)
  set(USE_QRCODE 0)
endif()
if(NOT ENABLE_FUZZ)
  string(TOLOWER "${WITH_GUI}" _gui_cfg)
  set(_gui_needs_qt_config OFF)
  if(_gui_cfg STREQUAL "qt5" OR _gui_cfg STREQUAL "yes")
    set(_gui_needs_qt_config ON)
  elseif(_gui_cfg STREQUAL "auto")
    find_package(Qt5 5.5 QUIET COMPONENTS Core Widgets Network)
    if(Qt5_FOUND)
      set(_gui_needs_qt_config ON)
    endif()
  endif()
  if(_gui_needs_qt_config)
    find_package(Qt5 5.5 QUIET COMPONENTS Core Widgets Network DBus)
    if(Qt5DBus_FOUND)
      set(USE_DBUS 1)
    else()
      set(USE_DBUS 0)
    endif()
    if(WITH_QRENCODE STREQUAL "no")
      set(USE_QRCODE 0)
    else()
      pkg_check_modules(libqrencode IMPORTED_TARGET QUIET libqrencode)
      if(libqrencode_FOUND)
        set(USE_QRCODE 1)
      else()
        set(USE_QRCODE 0)
        if(WITH_QRENCODE STREQUAL "yes")
          message(FATAL_ERROR "WITH_QRENCODE=yes but libqrencode was not found (pkg-config).")
        endif()
      endif()
    endif()
  endif()
endif()

#=============================
# Generated headers and config files
#=============================
file(MAKE_DIRECTORY ${CMAKE_BINARY_DIR}/src/config)
configure_file(
  ${PROJECT_SOURCE_DIR}/cmake/bitcoin-config.h.cmake.in
  ${CMAKE_BINARY_DIR}/src/config/bitcoin-config.h
  @ONLY
)

if(ENABLE_WALLET)
  set(ENABLE_WALLET_LINE_INI "ENABLE_WALLET=true")
else()
  set(ENABLE_WALLET_LINE_INI "# ENABLE_WALLET=false")
endif()
if(USE_SQLITE)
  set(USE_SQLITE_LINE_INI "USE_SQLITE=true")
else()
  set(USE_SQLITE_LINE_INI "# USE_SQLITE=false")
endif()
if(ENABLE_UTIL_CLI)
  set(ENABLE_CLI_LINE_INI "ENABLE_CLI=true")
else()
  set(ENABLE_CLI_LINE_INI "# ENABLE_CLI=false")
endif()
if(ENABLE_WALLET AND ENABLE_UTIL_WALLET)
  set(ENABLE_WALLET_TOOL_LINE_INI "ENABLE_WALLET_TOOL=true")
else()
  set(ENABLE_WALLET_TOOL_LINE_INI "# ENABLE_WALLET_TOOL=false")
endif()
if(WITH_DAEMON)
  set(ENABLE_BITCOIND_LINE_INI "ENABLE_BITCOIND=true")
else()
  set(ENABLE_BITCOIND_LINE_INI "# ENABLE_BITCOIND=false")
endif()
if(ENABLE_FUZZ)
  set(ENABLE_FUZZ_LINE_INI "ENABLE_FUZZ=true")
else()
  set(ENABLE_FUZZ_LINE_INI "# ENABLE_FUZZ=false")
endif()
if(ENABLE_ZMQ_VALUE)
  set(ENABLE_ZMQ_LINE_INI "ENABLE_ZMQ=true")
else()
  set(ENABLE_ZMQ_LINE_INI "# ENABLE_ZMQ=false")
endif()

configure_file(
  ${PROJECT_SOURCE_DIR}/test/config.ini.cmake.in
  ${CMAKE_BINARY_DIR}/test/config.ini
  @ONLY
)
