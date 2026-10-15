qt_add_executable(box2d_app
    src/main.cpp
    src/gamesettings.h
    src/gamesettings.cpp
    src/gamehaptics.h
    src/gamehaptics.cpp
    src/gamesound.h
    src/gamesound.cpp
)

qt_add_resources(box2d_app sounds
    PREFIX /
    FILES
        sounds/flipper_up.wav
        sounds/flipper_down.wav
        sounds/ding.wav
        sounds/bump.wav
        sounds/thud.wav
        sounds/reward.wav
        sounds/launch.wav
        sounds/level_up.wav
        sounds/ball_lost.wav
        sounds/game_over.wav
        sounds/new_record.wav
        sounds/wood_knock.wav
        sounds/wood_creak.wav
        sounds/bell_small.wav
        sounds/bell_ding.wav
        sounds/bong.wav
        sounds/chime_up.wav
        sounds/match_strike.wav
        sounds/flame_whoosh.wav
        sounds/kettle_whistle.wav
        sounds/purr.wav
        sounds/squeak.wav
        sounds/metal_ding.wav
        sounds/spark.wav
        sounds/tick.wav
        sounds/clock_ring.wav
        sounds/radio_static.wav
        sounds/radio_beep.wav
        sounds/page_turn.wav
        sounds/lock_rattle.wav
        sounds/flour_puff.wav
        sounds/rope_creak.wav
        sounds/wind_gust.wav
        sounds/thunder.wav
        sounds/rain_iron.wav
        sounds/ship_horn.wav
        sounds/glass_wipe.wav
        sounds/gear_clank.wav
        sounds/splash.wav
        sounds/item_get.wav
        sounds/light_on.wav
        sounds/stairs_open.wav
        sounds/ball_save.wav
)

qt_add_resources(box2d_app dmd_scenes
    PREFIX /dmd
    BASE dmd
    FILES
        dmd/logo.dmd
        dmd/score.dmd
        dmd/ball_lost.dmd
        dmd/jackpot.dmd
        dmd/chase.dmd
)

qt_add_resources(box2d_app story
    PREFIX /story
    BASE story
    FILES
        story/floors.json
        story/texts_pl.json
)

qt_add_qml_module(box2d_app
    URI App
    VERSION 1.0
    RESOURCE_PREFIX /
    QML_FILES
        qml/main.qml
        qml/PinballDemo.qml
        qml/PinballGame.qml
        qml/ScorePopup.qml
        qml/Flipper.qml
        qml/Pivot.qml
        qml/Wall.qml
        qml/Ball.qml
        qml/Bumper.qml
        qml/Slingshot.qml
        qml/Plunger.qml
        qml/Spinner.qml
        qml/Gate.qml
        qml/DropTarget.qml
        qml/KickoutHole.qml
        qml/Magnet.qml
        qml/Rollover.qml
        qml/CurvedRamp.qml
        qml/TableFrame.qml
        qml/SectionClassic.qml
        qml/SectionIce.qml
        qml/SectionFire.qml
)

target_link_libraries(box2d_app PRIVATE
    Qt6::Core
    Qt6::Quick
    box2d_qml_lib
    dmd_lib
    app_platform
)

if(TARGET Qt6::Multimedia)
    target_link_libraries(box2d_app PRIVATE Qt6::Multimedia)
    target_compile_definitions(box2d_app PRIVATE HAVE_QT_MULTIMEDIA)
elseif(NOT ANDROID)
    message(WARNING "Qt6 Multimedia not found: the game will be silent")
endif()

if(CMAKE_BUILD_TYPE STREQUAL "Debug" AND NOT ANDROID)
    target_compile_definitions(box2d_app PRIVATE
        QML_LIVE_ENABLED
        QML_SOURCE_DIR="${CMAKE_CURRENT_SOURCE_DIR}/qml"
    )
endif()

install(TARGETS box2d_app
    BUNDLE DESTINATION .
    LIBRARY DESTINATION ${CMAKE_INSTALL_LIBDIR}
    RUNTIME DESTINATION ${CMAKE_INSTALL_BINDIR}
)
