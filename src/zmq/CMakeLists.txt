# Copyright (c) 2024-present The Zork Network developers
# Distributed under the MIT software license, see the accompanying
# file COPYING or https://opensource.org/license/mit.

if(NOT ENABLE_ZMQ_VALUE)
  return()
endif()

add_library(bitcoin_zmq STATIC
  zmqabstractnotifier.cpp
  zmqnotificationinterface.cpp
  zmqpublishnotifier.cpp
  zmqrpc.cpp
  zmqutil.cpp
)
zorkcoin_target_common(bitcoin_zmq)
