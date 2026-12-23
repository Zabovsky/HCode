cmake_minimum_required(VERSION 3.5.0)
project(hcodenode)

set(CMAKE_CXX_STANDARD 20)
set(CMAKE_CXX_STANDARD_REQUIRED ON)

set(NATIVERENDER_ROOT_PATH ${CMAKE_CURRENT_SOURCE_DIR})
set(NODE_LIB_DIR ${CMAKE_CURRENT_SOURCE_DIR}/../../../libs/arm64-v8a)

add_library(hcodenode SHARED main.cpp)

target_include_directories(hcodenode PRIVATE
  ${NATIVERENDER_ROOT_PATH}
)

target_link_libraries(hcodenode PUBLIC
  libace_napi.z.so
  libhilog_ndk.z.so
  ${NODE_LIB_DIR}/libnode.so.147
  c++_shared
)

set_target_properties(hcodenode PROPERTIES
  OUTPUT_NAME hcodenode
  BUILD_RPATH ""
  INSTALL_RPATH ""
  SKIP_BUILD_RPATH TRUE
  BUILD_WITH_INSTALL_RPATH FALSE
)
