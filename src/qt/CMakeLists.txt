# Copyright (c) 2024-present The Zork Network developers
# Distributed under the MIT software license, see the accompanying
# file COPYING or https://opensource.org/license/mit.

# Full Qt GUI — mirrors src/Makefile.qt.include + Makefile.qt_locale.include.

find_package(Qt5 5.5 REQUIRED COMPONENTS
  Core
  Widgets
  Network
  LinguistTools
  PrintSupport
  OPTIONAL_COMPONENTS
    DBus
)
find_package(Qt5Svg QUIET)

set(CMAKE_AUTOMOC ON)
set(CMAKE_AUTORCC ON)
# UIC outputs are produced explicitly into ${CMAKE_BINARY_DIR}/src/qt/forms (see below).
set(CMAKE_AUTOUIC OFF)

if(APPLE)
  enable_language(OBJCXX)
endif()

set(_qt_forms
  ${CMAKE_CURRENT_SOURCE_DIR}/forms/addressbookpage.ui
  ${CMAKE_CURRENT_SOURCE_DIR}/forms/askpassphrasedialog.ui
  ${CMAKE_CURRENT_SOURCE_DIR}/forms/coincontroldialog.ui
  ${CMAKE_CURRENT_SOURCE_DIR}/forms/createwalletdialog.ui
  ${CMAKE_CURRENT_SOURCE_DIR}/forms/editaddressdialog.ui
  ${CMAKE_CURRENT_SOURCE_DIR}/forms/helpmessagedialog.ui
  ${CMAKE_CURRENT_SOURCE_DIR}/forms/intro.ui
  ${CMAKE_CURRENT_SOURCE_DIR}/forms/modaloverlay.ui
  ${CMAKE_CURRENT_SOURCE_DIR}/forms/openuridialog.ui
  ${CMAKE_CURRENT_SOURCE_DIR}/forms/optionsdialog.ui
  ${CMAKE_CURRENT_SOURCE_DIR}/forms/overviewpage.ui
  ${CMAKE_CURRENT_SOURCE_DIR}/forms/psbtoperationsdialog.ui
  ${CMAKE_CURRENT_SOURCE_DIR}/forms/receivecoinsdialog.ui
  ${CMAKE_CURRENT_SOURCE_DIR}/forms/receiverequestdialog.ui
  ${CMAKE_CURRENT_SOURCE_DIR}/forms/debugwindow.ui
  ${CMAKE_CURRENT_SOURCE_DIR}/forms/sendcoinsdialog.ui
  ${CMAKE_CURRENT_SOURCE_DIR}/forms/sendcoinsentry.ui
  ${CMAKE_CURRENT_SOURCE_DIR}/forms/signverifymessagedialog.ui
  ${CMAKE_CURRENT_SOURCE_DIR}/forms/transactiondescdialog.ui
)

set(_qt_base_cpp
  bantablemodel.cpp
  bitcoin.cpp
  bitcoinaddressvalidator.cpp
  bitcoinamountfield.cpp
  bitcoingui.cpp
  bitcoinunits.cpp
  clientmodel.cpp
  csvmodelwriter.cpp
  guiutil.cpp
  intro.cpp
  modaloverlay.cpp
  networkstyle.cpp
  notificator.cpp
  optionsdialog.cpp
  optionsmodel.cpp
  peertablemodel.cpp
  platformstyle.cpp
  qvalidatedlineedit.cpp
  qvaluecombobox.cpp
  rpcconsole.cpp
  splashscreen.cpp
  trafficgraphwidget.cpp
  utilitydialog.cpp
)

set(_qt_wallet_cpp
  addressbookpage.cpp
  addresstablemodel.cpp
  askpassphrasedialog.cpp
  coincontroldialog.cpp
  coincontroltreewidget.cpp
  createwalletdialog.cpp
  editaddressdialog.cpp
  openuridialog.cpp
  overviewpage.cpp
  paymentserver.cpp
  psbtoperationsdialog.cpp
  qrimagewidget.cpp
  receivecoinsdialog.cpp
  receiverequestdialog.cpp
  recentrequeststablemodel.cpp
  sendcoinsdialog.cpp
  sendcoinsentry.cpp
  signverifymessagedialog.cpp
  transactiondesc.cpp
  transactiondescdialog.cpp
  transactionfilterproxy.cpp
  transactiontablemodel.cpp
  transactionview.cpp
  walletcontroller.cpp
  walletframe.cpp
  walletmodel.cpp
  walletmodeltransaction.cpp
  walletview.cpp
)

set(_qt_sources ${_qt_base_cpp})
if(WIN32)
  list(APPEND _qt_sources winshutdownmonitor.cpp)
endif()
if(ENABLE_WALLET)
  list(APPEND _qt_sources ${_qt_wallet_cpp})
endif()

if(APPLE)
  list(APPEND _qt_sources
    macdockiconhandler.mm
    macnotificationhandler.mm
    macos_appnap.mm
  )
endif()

list(TRANSFORM _qt_sources PREPEND "${CMAKE_CURRENT_SOURCE_DIR}/")

set(_qt_qrc
  ${CMAKE_CURRENT_SOURCE_DIR}/bitcoin.qrc
  ${CMAKE_CURRENT_SOURCE_DIR}/bitcoin_locale.qrc
)

file(GLOB _qt_ts_files "${CMAKE_CURRENT_SOURCE_DIR}/locale/bitcoin_*.ts")
qt5_add_translation(_qt_qm_files ${_qt_ts_files})

file(MAKE_DIRECTORY "${CMAKE_BINARY_DIR}/src/qt/forms")

# Explicit UIC: sources use #include <qt/forms/ui_*.h> with ${CMAKE_BINARY_DIR}/src on the include path.
set(_qt_uic_outputs "")
foreach(_ui ${_qt_forms})
  get_filename_component(_abs_ui "${_ui}" ABSOLUTE)
  get_filename_component(_uibase "${_ui}" NAME_WE)
  set(_uih "${CMAKE_BINARY_DIR}/src/qt/forms/ui_${_uibase}.h")
  add_custom_command(OUTPUT "${_uih}"
    COMMAND Qt5::uic -o "${_uih}" "${_abs_ui}"
    DEPENDS "${_abs_ui}"
    VERBATIM)
  list(APPEND _qt_uic_outputs "${_uih}")
endforeach()

add_library(bitcoin_qt_static STATIC
  ${_qt_sources}
  ${_qt_uic_outputs}
  ${_qt_qrc}
  # Header-only Q_OBJECT (no .cpp); AUTOMOC must see the header on the target.
  ${CMAKE_CURRENT_SOURCE_DIR}/transactionoverviewwidget.h
)
set_target_properties(bitcoin_qt_static PROPERTIES AUTOMOC ON AUTOUIC OFF AUTORCC ON)
add_dependencies(bitcoin_qt_static gen_build_header)

set_source_files_properties(${_qt_qm_files} PROPERTIES GENERATED TRUE)
add_custom_target(zorkcoin_qt_translations DEPENDS ${_qt_qm_files})
add_dependencies(bitcoin_qt_static zorkcoin_qt_translations)

target_include_directories(bitcoin_qt_static PRIVATE
  ${ZORKCOIN_COMMON_INCLUDES}
  ${CMAKE_CURRENT_SOURCE_DIR}
  ${CMAKE_CURRENT_BINARY_DIR}
)
target_compile_definitions(bitcoin_qt_static PRIVATE QT_NO_KEYWORDS)

target_link_libraries(bitcoin_qt_static PUBLIC
  Qt5::Core
  Qt5::Widgets
  Qt5::Network
  Qt5::PrintSupport
)
if(Qt5DBus_FOUND AND USE_DBUS)
  target_link_libraries(bitcoin_qt_static PUBLIC Qt5::DBus)
endif()
if(Qt5Svg_FOUND)
  target_link_libraries(bitcoin_qt_static PUBLIC Qt5::Svg)
endif()
if(USE_QRCODE)
  target_link_libraries(bitcoin_qt_static PUBLIC PkgConfig::libqrencode)
endif()

set_target_properties(bitcoin_qt_static PROPERTIES
  POSITION_INDEPENDENT_CODE ON
)

add_executable(zorkcoin-qt main.cpp)
add_dependencies(zorkcoin-qt gen_build_header)
target_include_directories(zorkcoin-qt PRIVATE
  ${ZORKCOIN_COMMON_INCLUDES}
  ${CMAKE_CURRENT_SOURCE_DIR}
  ${CMAKE_CURRENT_BINARY_DIR}
)
target_compile_definitions(zorkcoin-qt PRIVATE QT_NO_KEYWORDS)
zorkcoin_target_common(zorkcoin-qt)
zorkcoin_link_qt_exe(zorkcoin-qt)

if(WIN32)
  enable_language(RC)
  target_sources(zorkcoin-qt PRIVATE ${CMAKE_CURRENT_SOURCE_DIR}/res/bitcoin-qt-res.rc)
  target_include_directories(zorkcoin-qt PRIVATE
    ${CMAKE_SOURCE_DIR}/src
    ${CMAKE_CURRENT_SOURCE_DIR}/res
  )
  if(MINGW)
    target_link_options(zorkcoin-qt PRIVATE -mwindows)
  endif()
endif()

set_target_properties(zorkcoin-qt PROPERTIES
  RUNTIME_OUTPUT_DIRECTORY ${CMAKE_BINARY_DIR}/src/qt
)

if(BUILD_MULTIPROCESS)
  add_executable(zorkcoin-gui main.cpp)
  add_dependencies(zorkcoin-gui gen_build_header)
  target_include_directories(zorkcoin-gui PRIVATE
    ${ZORKCOIN_COMMON_INCLUDES}
    ${CMAKE_CURRENT_SOURCE_DIR}
    ${CMAKE_CURRENT_BINARY_DIR}
  )
  target_compile_definitions(zorkcoin-gui PRIVATE QT_NO_KEYWORDS)
  zorkcoin_target_common(zorkcoin-gui)
  zorkcoin_link_qt_exe(zorkcoin-gui)
  if(WIN32)
    target_sources(zorkcoin-gui PRIVATE ${CMAKE_CURRENT_SOURCE_DIR}/res/bitcoin-qt-res.rc)
    target_include_directories(zorkcoin-gui PRIVATE
      ${CMAKE_SOURCE_DIR}/src
      ${CMAKE_CURRENT_SOURCE_DIR}/res
    )
    if(MINGW)
      target_link_options(zorkcoin-gui PRIVATE -mwindows)
    endif()
  endif()
  set_target_properties(zorkcoin-gui PROPERTIES
    RUNTIME_OUTPUT_DIRECTORY ${CMAKE_BINARY_DIR}/src/qt
  )
endif()

if(ENABLE_TESTS AND ENABLE_GUI_TESTS)
  find_package(Qt5 5.5 REQUIRED COMPONENTS Test)
  file(MAKE_DIRECTORY ${CMAKE_BINARY_DIR}/src/qt/test)
  set(_qt_test_sources
    ${CMAKE_CURRENT_SOURCE_DIR}/test/apptests.cpp
    ${CMAKE_CURRENT_SOURCE_DIR}/test/compattests.cpp
    ${CMAKE_CURRENT_SOURCE_DIR}/test/rpcnestedtests.cpp
    ${CMAKE_CURRENT_SOURCE_DIR}/test/test_main.cpp
    ${CMAKE_CURRENT_SOURCE_DIR}/test/uritests.cpp
    ${CMAKE_CURRENT_SOURCE_DIR}/test/util.cpp
    ${CMAKE_CURRENT_SOURCE_DIR}/test/apptests.h
    ${CMAKE_CURRENT_SOURCE_DIR}/test/compattests.h
    ${CMAKE_CURRENT_SOURCE_DIR}/test/rpcnestedtests.h
    ${CMAKE_CURRENT_SOURCE_DIR}/test/uritests.h
    ${CMAKE_CURRENT_SOURCE_DIR}/test/util.h
  )
  if(ENABLE_WALLET)
    list(APPEND _qt_test_sources
      ${CMAKE_CURRENT_SOURCE_DIR}/test/addressbooktests.cpp
      ${CMAKE_CURRENT_SOURCE_DIR}/test/addressbooktests.h
      ${CMAKE_CURRENT_SOURCE_DIR}/test/wallettests.cpp
      ${CMAKE_CURRENT_SOURCE_DIR}/test/wallettests.h
      ${CMAKE_SOURCE_DIR}/src/wallet/test/wallet_test_fixture.cpp
    )
  endif()
  add_executable(test_zorkcoin-qt ${_qt_test_sources})
  add_dependencies(test_zorkcoin-qt gen_build_header)
  target_include_directories(test_zorkcoin-qt PRIVATE
    ${ZORKCOIN_COMMON_INCLUDES}
    ${CMAKE_CURRENT_SOURCE_DIR}
    ${CMAKE_CURRENT_BINARY_DIR}
  )
  target_compile_definitions(test_zorkcoin-qt PRIVATE QT_NO_KEYWORDS)
  zorkcoin_target_common(test_zorkcoin-qt)
  set_target_properties(test_zorkcoin-qt PROPERTIES AUTOMOC ON AUTOUIC OFF)
  target_link_libraries(test_zorkcoin-qt PRIVATE bitcoin_qt_static Qt5::Test)
  zorkcoin_link_qt_test_exe(test_zorkcoin-qt)
  set_target_properties(test_zorkcoin-qt PROPERTIES
    RUNTIME_OUTPUT_DIRECTORY ${CMAKE_BINARY_DIR}/src/qt/test
  )
  add_test(NAME test_zorkcoin-qt COMMAND test_zorkcoin-qt)
endif()
