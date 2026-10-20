qt_add_library(dmd_lib STATIC
    src/dmdsource.h
    src/dmdsource.cpp
    src/dmddocument.h
    src/dmddocument.cpp
    src/dmdfont.h
    src/dmdfont.cpp
    src/dmdrenderer.h
    src/dmdrenderer.cpp
    src/dmdplayer.h
    src/dmdplayer.cpp
    src/dmdlook.h
    src/dmdlook.cpp
    src/dotmatrixdisplay.h
    src/dotmatrixdisplay.cpp
    src/dmdqmlmodule.h
    src/dmdqmlmodule.cpp
)

qt_add_resources(dmd_lib dmd_fonts
    PREFIX /dmd
    FILES
        fonts/3x5.dmd
        fonts/5x7.dmd
        fonts/8x8.dmd
        fonts/10x14.dmd
)

target_include_directories(dmd_lib PUBLIC
    ${CMAKE_CURRENT_SOURCE_DIR}/src
)

target_link_libraries(dmd_lib PUBLIC
    Qt6::Core
    Qt6::Gui
    Qt6::Qml
    Qt6::Quick
)

if(NOT ANDROID)
    qt_add_executable(dmdcheck tools/dmdcheck.cpp)
    target_link_libraries(dmdcheck PRIVATE dmd_lib)

    if(TARGET Qt6::Test)
        foreach(test tst_dmddocument tst_dmdfont tst_dmdrenderer tst_dmdplayer)
            qt_add_executable(${test} tests/${test}.cpp)
            target_link_libraries(${test} PRIVATE dmd_lib Qt6::Test)
            add_test(NAME ${test} COMMAND ${test})
        endforeach()

        qt_add_executable(tst_dotmatrixdisplay tests/tst_dotmatrixdisplay.cpp)
        target_link_libraries(tst_dotmatrixdisplay PRIVATE dmd_lib Qt6::Test)
        add_test(NAME tst_dotmatrixdisplay COMMAND tst_dotmatrixdisplay)
        set_tests_properties(tst_dotmatrixdisplay PROPERTIES ENVIRONMENT "QT_QPA_PLATFORM=offscreen")
    else()
        message(WARNING "Qt6 Test not found: DMD unit tests are not built")
    endif()
endif()
