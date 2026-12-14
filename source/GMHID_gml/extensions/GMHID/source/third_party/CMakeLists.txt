cmake_minimum_required(VERSION 3.18)

# =============================================================================
# GMHID third_party: hidapi 0.16.0 (libusb/hidapi, BSD licence option), built from source into the extension.
#   Windows: windows/hid.c (hid.dll + cfgmgr32.dll, loaded at run time)
#   macOS:   mac/hid.c (IOKit IOHIDManager)
#   Linux:   linux/hid.c (hidraw + libudev)
#   Android: none (the Java side uses the USB host API)
# Every hidapi symbol is renamed hid_* -> gmhidapi_* (gmhid/gmhid_hidapi_rename.h): the extension's own functions
# are called hid_* too. Built as an OBJECT library so its objects go straight into the extension's library.
# =============================================================================

enable_language(C)
add_library(ext_third_party INTERFACE)

set(HIDAPI_VERSION "0.16.0")
set(HIDAPI_ROOT "${CMAKE_CURRENT_LIST_DIR}/hidapi")
set(GMHID_TP_ROOT "${CMAKE_CURRENT_LIST_DIR}/gmhid")

if(NOT EXISTS "${HIDAPI_ROOT}/hidapi/hidapi.h")
  message(FATAL_ERROR "[third_party] hidapi sources not found. Searched: ${HIDAPI_ROOT}/hidapi/hidapi.h")
endif()

set(_GMHID_HIDAPI_SRC "")
if(WIN32)
  set(_GMHID_HIDAPI_SRC "${GMHID_TP_ROOT}/gmhidapi_windows.c")
  set(_GMHID_HIDAPI_INC "${HIDAPI_ROOT}/windows")
elseif(APPLE)
  if(NOT ((CMAKE_OSX_SYSROOT MATCHES "iphone") OR (CMAKE_OSX_SYSROOT MATCHES "appletv")))
    set(_GMHID_HIDAPI_SRC "${GMHID_TP_ROOT}/gmhidapi_mac.c")
    set(_GMHID_HIDAPI_INC "${HIDAPI_ROOT}/mac")
  endif()
elseif(ANDROID)
  # nothing: Android is the Java extension
elseif(UNIX)
  set(_GMHID_HIDAPI_SRC "${GMHID_TP_ROOT}/gmhidapi_linux.c")
  set(_GMHID_HIDAPI_INC "${HIDAPI_ROOT}/linux")
endif()

target_include_directories(ext_third_party INTERFACE "${HIDAPI_ROOT}/hidapi" "${GMHID_TP_ROOT}")
# hidapi's functions stay inside the extension's library: no dllexport, renamed, hidden
target_compile_definitions(ext_third_party INTERFACE "HID_API_EXPORT=" HID_API_NO_EXPORT_DEFINE)

if(_GMHID_HIDAPI_SRC)
  add_library(tp_hidapi OBJECT "${_GMHID_HIDAPI_SRC}")
  set_target_properties(tp_hidapi PROPERTIES POSITION_INDEPENDENT_CODE ON C_VISIBILITY_PRESET hidden C_STANDARD 11)
  target_include_directories(tp_hidapi PRIVATE "${HIDAPI_ROOT}/hidapi" "${_GMHID_HIDAPI_INC}" "${GMHID_TP_ROOT}")
  target_compile_definitions(tp_hidapi PRIVATE "HID_API_EXPORT=" HID_API_NO_EXPORT_DEFINE)

  if(MSVC)
    target_compile_definitions(tp_hidapi PRIVATE _CRT_SECURE_NO_WARNINGS _CRT_NONSTDC_NO_DEPRECATE UNICODE _UNICODE)
    target_compile_options(tp_hidapi PRIVATE /W1)   # third-party code: keep its warnings out of our /W4 build
  else()
    target_compile_options(tp_hidapi PRIVATE -w)
  endif()

  if(APPLE)
    target_link_libraries(ext_third_party INTERFACE "-framework IOKit" "-framework CoreFoundation")
  elseif(UNIX)
    target_compile_definitions(tp_hidapi PRIVATE _GNU_SOURCE)
    find_package(PkgConfig QUIET)
    if(PkgConfig_FOUND)
      pkg_check_modules(GMHID_UDEV QUIET libudev)
    endif()
    if(GMHID_UDEV_FOUND)
      target_include_directories(tp_hidapi PRIVATE ${GMHID_UDEV_INCLUDE_DIRS})
      target_link_libraries(ext_third_party INTERFACE ${GMHID_UDEV_LINK_LIBRARIES})
    else()
      find_library(GMHID_UDEV_LIB udev)
      if(NOT GMHID_UDEV_LIB)
        message(FATAL_ERROR "[third_party] libudev not found (install libudev-dev). Searched: pkg-config libudev, "
                            "find_library(udev)")
      endif()
      target_link_libraries(ext_third_party INTERFACE ${GMHID_UDEV_LIB})
    endif()
    target_link_libraries(ext_third_party INTERFACE pthread)
  endif()

  if(NOT EXT_MAIN_TARGET)
    set(EXT_MAIN_TARGET "${PROJECT_NAME}")
  endif()
  target_sources(${EXT_MAIN_TARGET} PRIVATE $<TARGET_OBJECTS:tp_hidapi>)
  target_compile_definitions(ext_third_party INTERFACE GMHID_HAS_HIDAPI=1 "GMHID_HIDAPI_VERSION=\"${HIDAPI_VERSION}\"")
endif()

set(EXT_TP_RUNTIME_DLLS "" PARENT_SCOPE)
