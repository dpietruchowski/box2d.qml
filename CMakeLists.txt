cmake_minimum_required(VERSION 3.16)

project(box2d_qml VERSION 0.1.0 LANGUAGES C CXX)

set(CMAKE_CXX_STANDARD 20)
set(CMAKE_CXX_STANDARD_REQUIRED ON)

find_package(Qt6 REQUIRED COMPONENTS Core Gui Qml Quick LinguistTools)
find_package(Qt6 OPTIONAL_COMPONENTS Svg)
if(ANDROID)
    find_package(Qt6 REQUIRED COMPONENTS CorePrivate)
endif()
if(NOT ANDROID)
    find_package(Qt6 QUIET COMPONENTS Multimedia)
    find_package(Qt6 QUIET COMPONENTS Test)
endif()

qt_standard_project_setup()

include(libs/cmake/AppProject.cmake)
app_load_env(${CMAKE_SOURCE_DIR}/app.env)

if(ANDROID AND NOT CMAKE_BUILD_TYPE)
    set(CMAKE_BUILD_TYPE Release)
endif()

enable_testing()

add_subdirectory(third_party/box2d)

add_subdirectory(libs/cpp/platform)
add_subdirectory(lib)
add_subdirectory(dmd)
add_subdirectory(src)

if(ANDROID)
    app_configure_android(${APP_TARGET}
        PACKAGE_NAME "${ANDROID_PACKAGE}"
        VERSION_CODE ${VERSION_CODE}
        VERSION_NAME "${VERSION_NAME}"
        KEYSTORE "${CMAKE_SOURCE_DIR}/${ANDROID_KEYSTORE}"
        KEY_ALIAS "${ANDROID_KEY_ALIAS}"
        PACKAGE_SOURCE_DIR "${CMAKE_SOURCE_DIR}/android"
    )
endif()
