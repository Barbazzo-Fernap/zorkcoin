# Copyright (c) 2024-present The Zork Network developers
# Distributed under the MIT software license, see the accompanying
# file COPYING or https://opensource.org/license/mit.

# Qt GUI: full parity requires moc/uic/rcc rules (see src/Makefile.qt.include).
# This module wires find_package and documents the gap; extend with AUTOMOC targets.

find_package(Qt5 5.5 QUIET COMPONENTS
  Core
  Widgets
  Network
  LinguistTools
  PrintSupport
  OPTIONAL_COMPONENTS
    DBus
    Svg
)
if(NOT Qt5_FOUND)
  message(WARNING "Qt5 not found - zorkcoin-qt is not built. Install Qt5 dev packages or set CMAKE_PREFIX_PATH.")
  return()
endif()

set(CMAKE_AUTOMOC ON)
set(CMAKE_AUTORCC ON)
set(CMAKE_AUTOUIC ON)

# zorkcoin-qt: link stack mirrors Makefile.qt.include zorkcoin_qt_ldadd (simplified).
add_executable(zorkcoin-qt
  ${CMAKE_SOURCE_DIR}/src/qt/main.cpp
)
target_include_directories(zorkcoin-qt PRIVATE
  ${ZORKCOIN_COMMON_INCLUDES}
  ${Qt5Core_INCLUDE_DIRS}
  ${Qt5Widgets_INCLUDE_DIRS}
  ${Qt5Network_INCLUDE_DIRS}
)
target_compile_definitions(zorkcoin-qt PRIVATE QT_NO_KEYWORDS)
zorkcoin_link_daemon(zorkcoin-qt)
target_link_libraries(zorkcoin-qt PRIVATE
  Qt5::Core
  Qt5::Widgets
  Qt5::Network
)
if(Qt5DBus_FOUND)
  target_link_libraries(zorkcoin-qt PRIVATE Qt5::DBus)
endif()
set_target_properties(zorkcoin-qt PROPERTIES
  RUNTIME_OUTPUT_DIRECTORY ${CMAKE_BINARY_DIR}/src/qt
)

message(WARNING "CMake Qt build is minimal (main.cpp only). For full GUI, use Autotools or extend src/cmake/qt/CMakeLists.txt with libbitcoinqt sources and generated moc/uic/rcc.")

if(BUILD_MULTIPROCESS)
  add_executable(zorkcoin-gui ${CMAKE_SOURCE_DIR}/src/qt/main.cpp)
  target_include_directories(zorkcoin-gui PRIVATE ${ZORKCOIN_COMMON_INCLUDES})
  target_compile_definitions(zorkcoin-gui PRIVATE QT_NO_KEYWORDS)
  zorkcoin_link_daemon(zorkcoin-gui)
  target_link_libraries(zorkcoin-gui PRIVATE
    Qt5::Core
    Qt5::Widgets
    Qt5::Network
  )
  set_target_properties(zorkcoin-gui PROPERTIES
    RUNTIME_OUTPUT_DIRECTORY ${CMAKE_BINARY_DIR}/src/qt
  )
endif()
