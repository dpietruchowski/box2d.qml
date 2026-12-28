qt_add_executable(box2d_app
    src/main.cpp
    src/gamesettings.h
    src/gamesettings.cpp
    src/gamelanguage.h
    src/gamelanguage.cpp
    src/gamehaptics.h
    src/gamehaptics.cpp
    src/gamesound.h
    src/gamesound.cpp
    src/gamemusic.h
    src/gamemusic.cpp
    src/framemeter.h
    src/framemeter.cpp
    src/devcommands.h
    src/devcommands.cpp
    src/glowimageprovider.h
    src/glowimageprovider.cpp
    src/queststate.h
    src/queststate.cpp
    src/tapfilter.h
    src/tapfilter.cpp
    src/tapsensor.h
    src/tapsensor.cpp
    src/shakedetector.h
    src/shakedetector.cpp
    ${CMAKE_SOURCE_DIR}/libs/cpp/qmlutils/coloredsvgprovider.h
    ${CMAKE_SOURCE_DIR}/libs/cpp/qmlutils/coloredsvgprovider.cpp
)

target_include_directories(box2d_app PRIVATE ${CMAKE_SOURCE_DIR}/libs/cpp)

file(GLOB symbol_files CONFIGURE_DEPENDS ${CMAKE_CURRENT_SOURCE_DIR}/symbols/*.svg)
qt_add_resources(box2d_app symbols
    PREFIX /symbols
    BASE symbols
    FILES ${symbol_files}
)

file(GLOB art_files CONFIGURE_DEPENDS ${CMAKE_CURRENT_SOURCE_DIR}/art/*.svg)
qt_add_resources(box2d_app art
    PREFIX /art
    BASE art
    FILES ${art_files}
)

set(shadow_dir ${CMAKE_CURRENT_BINARY_DIR}/art_shadow)
set(shadow_files)
foreach(art_file ${art_files})
    get_filename_component(art_name ${art_file} NAME)
    add_custom_command(
        OUTPUT ${shadow_dir}/${art_name}
        COMMAND ${CMAKE_COMMAND} -E make_directory ${shadow_dir}
        COMMAND ${CMAKE_COMMAND} -DIN=${art_file} -DOUT=${shadow_dir}/${art_name}
                -P ${CMAKE_CURRENT_SOURCE_DIR}/cmake/silhouette.cmake
        DEPENDS ${art_file} ${CMAKE_CURRENT_SOURCE_DIR}/cmake/silhouette.cmake
        VERBATIM
    )
    list(APPEND shadow_files ${shadow_dir}/${art_name})
endforeach()
target_sources(box2d_app PRIVATE ${shadow_files})
qt_add_resources(box2d_app art_shadow
    PREFIX /art/shadow
    BASE ${shadow_dir}
    FILES ${shadow_files}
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
        sounds/wood_break.wav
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
        sounds/chime_1.wav
        sounds/chime_2.wav
        sounds/chime_3.wav
        sounds/chime_4.wav
        sounds/chime_5.wav
        sounds/chime_6.wav
        sounds/chime_7.wav
        sounds/chime_8.wav
        sounds/chime_chord.wav
)

qt_add_resources(box2d_app music
    PREFIX /
    FILES
        music/night_watch.ogg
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

file(GLOB story_icon_files CONFIGURE_DEPENDS ${CMAKE_CURRENT_SOURCE_DIR}/dmd/story/icons/*.dmd)
qt_add_resources(box2d_app dmd_story
    PREFIX /dmd/story
    BASE dmd/story
    FILES
        dmd/story/status.dmd
        dmd/story/intro.dmd
        dmd/story/light_on.dmd
        dmd/story/page.dmd
        dmd/story/radio.dmd
        dmd/story/finale_ignite.dmd
        dmd/story/finale_ship.dmd
        dmd/story/dawn.dmd
        dmd/story/cat_sleep.dmd
        dmd/story/stairs_open.dmd
        dmd/story/floor_lit.dmd
        ${story_icon_files}
)

qt_add_resources(box2d_app story
    PREFIX /story
    BASE story
    FILES
        story/floors.json
)

set(translation_files
    i18n/pinball_de.ts
    i18n/pinball_en.ts
    i18n/pinball_es.ts
    i18n/pinball_fr.ts
    i18n/pinball_id.ts
    i18n/pinball_it.ts
    i18n/pinball_pt.ts
    i18n/pinball_ru.ts
    i18n/pinball_tr.ts
)
file(GLOB translated_sources CONFIGURE_DEPENDS
    ${CMAKE_CURRENT_SOURCE_DIR}/qml/*.qml
    ${CMAKE_CURRENT_SOURCE_DIR}/qml/game/*.qml
    ${CMAKE_CURRENT_SOURCE_DIR}/qml/kit/*.qml
    ${CMAKE_CURRENT_SOURCE_DIR}/qml/floors/*.qml
)
qt_add_translations(box2d_app
    TS_FILES ${translation_files}
    SOURCES ${translated_sources}
    LUPDATE_OPTIONS -no-obsolete -locations none -source-language pl
    QM_FILES_OUTPUT_VARIABLE qm_files
)
foreach(qm_file ${qm_files})
    get_filename_component(qm_name ${qm_file} NAME)
    set_source_files_properties(${qm_file} PROPERTIES QT_RESOURCE_ALIAS ${qm_name})
endforeach()
qt_add_resources(box2d_app i18n
    PREFIX /i18n
    FILES ${qm_files}
)

set_source_files_properties(qml/game/Theme.qml qml/game/Narrator.qml qml/game/Physics.qml qml/game/Story.qml PROPERTIES QT_QML_SINGLETON_TYPE TRUE)

qt_add_qml_module(box2d_app
    URI App
    VERSION 1.0
    RESOURCE_PREFIX /
    RESOURCES
        qml/game/qmldir
    QML_FILES
        qml/game/Theme.qml
        qml/game/Physics.qml
        qml/game/Narrator.qml
        qml/game/Story.qml
        qml/game/ChimeLadder.qml
        qml/game/LighthouseGame.qml
        qml/game/GameFlow.qml
        qml/game/FloorStage.qml
        qml/game/BallManager.qml
        qml/game/FlipperInput.qml
        qml/game/StatusStrip.qml
        qml/game/SideRail.qml
        qml/game/DmdSide.qml
        qml/game/DevPanel.qml
        qml/game/ChapterMenu.qml
        qml/game/ShiftSummary.qml
        qml/game/SettingsScreen.qml
        qml/kit/Decal.qml
        qml/kit/Insert.qml
        qml/kit/LightPool.qml
        qml/kit/kit.js
        qml/game/dmdicons.js
        qml/kit/StandupTarget.qml
        qml/kit/TargetBank.qml
        qml/kit/CatSpot.qml
        qml/kit/catspot.js
        qml/kit/SequenceTargets.qml
        qml/kit/TuningDial.qml
        qml/kit/LoopLane.qml
        qml/kit/ChaseLights.qml
        qml/kit/Gear.qml
        qml/kit/Mover.qml
        qml/kit/WindGust.qml
        qml/kit/LightningFlash.qml
        qml/kit/Beam.qml
        qml/kit/LightWave.qml
        qml/kit/FloorCelebration.qml
        qml/kit/Darkness.qml
        qml/kit/BallGlow.qml
        qml/kit/Floor.qml
        qml/kit/FloorFrame.qml
        qml/kit/FrameChain.qml
        qml/kit/FrameGate.qml
        qml/kit/StairsLane.qml
        qml/kit/StairsShaft.qml
        qml/kit/WireReturn.qml
        qml/kit/ArrivalWire.qml
        qml/kit/EntryLane.qml
        qml/kit/Ramp.qml
        qml/kit/LowerPlayfield.qml
        qml/kit/PostDot.qml
        qml/kit/RubberPost.qml
        qml/kit/SavePost.qml
        qml/kit/Objective.qml
        qml/kit/CaptiveBall.qml
        qml/kit/Kickback.qml
        qml/kit/TableProp.qml
        qml/kit/PropArt.qml
        qml/kit/PropLamps.qml
        qml/kit/PropInlet.qml
        qml/kit/PropSlide.qml
        qml/kit/PropHoist.qml
        qml/kit/PropPickup.qml
        qml/kit/ProgressDots.qml
        qml/kit/LevelSymbol.qml
        qml/kit/RopeWall.qml
        qml/kit/ShotArrow.qml
        qml/kit/SkillShot.qml
        qml/floors/Floor01GroundFloor.qml
        qml/floors/Floor02Storeroom.qml
        qml/floors/Floor03Kitchen.qml
        qml/floors/Floor04Bedroom.qml
        qml/floors/Floor05Radio.qml
        qml/floors/Floor06Workshop.qml
        qml/floors/Floor07Maps.qml
        qml/floors/Floor08Clock.qml
        qml/floors/Floor09Gallery.qml
        qml/floors/Floor10Lantern.qml
        qml/main.qml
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

if(TARGET Qt6::Svg)
    target_link_libraries(box2d_app PRIVATE Qt6::Svg)
endif()

if(NOT ANDROID AND TARGET Qt6::Test)
    qt_add_executable(tst_symbols
        tests/tst_symbols.cpp
        src/glowimageprovider.h
        src/glowimageprovider.cpp
        ${CMAKE_SOURCE_DIR}/libs/cpp/qmlutils/coloredsvgprovider.h
        ${CMAKE_SOURCE_DIR}/libs/cpp/qmlutils/coloredsvgprovider.cpp
    )
    target_include_directories(tst_symbols PRIVATE ${CMAKE_SOURCE_DIR}/libs/cpp src)
    target_link_libraries(tst_symbols PRIVATE Qt6::Core Qt6::Gui Qt6::Quick Qt6::Test)
    if(TARGET Qt6::Svg)
        target_link_libraries(tst_symbols PRIVATE Qt6::Svg)
    endif()
    target_compile_definitions(tst_symbols PRIVATE SYMBOLS_DIR="${CMAKE_CURRENT_SOURCE_DIR}/symbols")
    add_test(NAME tst_symbols COMMAND tst_symbols)
    set_tests_properties(tst_symbols PROPERTIES ENVIRONMENT "QT_QPA_PLATFORM=offscreen")

    qt_add_executable(tst_queststate
        tests/tst_queststate.cpp
        src/queststate.h
        src/queststate.cpp
    )
    target_include_directories(tst_queststate PRIVATE src)
    target_link_libraries(tst_queststate PRIVATE Qt6::Core Qt6::Gui Qt6::Test)
    target_compile_definitions(tst_queststate PRIVATE STORY_DIR="${CMAKE_CURRENT_SOURCE_DIR}/story")
    add_test(NAME tst_queststate COMMAND tst_queststate)

    qt_add_executable(tst_storydata
        tests/tst_storydata.cpp
        src/queststate.h
        src/queststate.cpp
        src/gamelanguage.h
        src/gamelanguage.cpp
        src/gamesettings.h
        src/gamesettings.cpp
    )
    qt_add_resources(tst_storydata story_i18n
        PREFIX /i18n
        FILES ${qm_files}
    )
    target_include_directories(tst_storydata PRIVATE src)
    target_link_libraries(tst_storydata PRIVATE Qt6::Core Qt6::Gui Qt6::Qml Qt6::Test dmd_lib)
    target_compile_definitions(tst_storydata PRIVATE
        STORY_DIR="${CMAKE_CURRENT_SOURCE_DIR}/story"
        STORY_QML="${CMAKE_CURRENT_SOURCE_DIR}/qml/game/Story.qml"
        DMD_STORY_DIR="${CMAKE_CURRENT_SOURCE_DIR}/dmd/story"
        SYMBOLS_DIR="${CMAKE_CURRENT_SOURCE_DIR}/symbols"
    )
    add_test(NAME tst_storydata COMMAND tst_storydata)

    qt_add_executable(tst_tapfilter
        tests/tst_tapfilter.cpp
        src/tapfilter.h
        src/tapfilter.cpp
    )
    target_include_directories(tst_tapfilter PRIVATE src)
    target_link_libraries(tst_tapfilter PRIVATE Qt6::Core Qt6::Test)
    add_test(NAME tst_tapfilter COMMAND tst_tapfilter)

    qt_add_executable(tst_shakedetector
        tests/tst_shakedetector.cpp
        src/shakedetector.h
        src/shakedetector.cpp
    )
    target_include_directories(tst_shakedetector PRIVATE src)
    target_link_libraries(tst_shakedetector PRIVATE Qt6::Core Qt6::Test)
    add_test(NAME tst_shakedetector COMMAND tst_shakedetector)

    qt_add_executable(tst_tapsensor
        tests/tst_tapsensor.cpp
        src/tapsensor.h
        src/tapsensor.cpp
        src/tapfilter.h
        src/tapfilter.cpp
        src/shakedetector.h
        src/shakedetector.cpp
    )
    target_include_directories(tst_tapsensor PRIVATE src)
    target_link_libraries(tst_tapsensor PRIVATE Qt6::Core Qt6::Test)
    add_test(NAME tst_tapsensor COMMAND tst_tapsensor)

    qt_add_executable(tst_worldevents
        tests/tst_worldevents.cpp
    )
    target_link_libraries(tst_worldevents PRIVATE box2d_qml_lib Qt6::Qml Qt6::Quick Qt6::Test)
    add_test(NAME tst_worldevents COMMAND tst_worldevents)
    set_tests_properties(tst_worldevents PROPERTIES ENVIRONMENT "QT_QPA_PLATFORM=offscreen")

    qt_add_executable(tst_worldmaterials
        tests/tst_worldmaterials.cpp
    )
    target_link_libraries(tst_worldmaterials PRIVATE box2d_qml_lib Qt6::Qml Qt6::Quick Qt6::Test)
    add_test(NAME tst_worldmaterials COMMAND tst_worldmaterials)
    set_tests_properties(tst_worldmaterials PROPERTIES ENVIRONMENT "QT_QPA_PLATFORM=offscreen")

    qt_add_executable(tst_bodypaint
        tests/tst_bodypaint.cpp
    )
    target_link_libraries(tst_bodypaint PRIVATE box2d_qml_lib Qt6::Qml Qt6::Quick Qt6::Test)
    add_test(NAME tst_bodypaint COMMAND tst_bodypaint)
    set_tests_properties(tst_bodypaint PROPERTIES ENVIRONMENT "QT_QPA_PLATFORM=offscreen")

    qt_add_executable(tst_bodyposition
        tests/tst_bodyposition.cpp
    )
    target_link_libraries(tst_bodyposition PRIVATE box2d_qml_lib Qt6::Qml Qt6::Quick Qt6::Test)
    add_test(NAME tst_bodyposition COMMAND tst_bodyposition)
    set_tests_properties(tst_bodyposition PROPERTIES ENVIRONMENT "QT_QPA_PLATFORM=offscreen")

    qt_add_executable(tst_colliders
        tests/tst_colliders.cpp
    )
    target_link_libraries(tst_colliders PRIVATE box2d_qml_lib Qt6::Qml Qt6::Quick Qt6::Test)
    add_test(NAME tst_colliders COMMAND tst_colliders)
    set_tests_properties(tst_colliders PROPERTIES ENVIRONMENT "QT_QPA_PLATFORM=offscreen")

    qt_add_executable(tst_joints
        tests/tst_joints.cpp
    )
    target_link_libraries(tst_joints PRIVATE box2d_qml_lib Qt6::Qml Qt6::Quick Qt6::Test)
    add_test(NAME tst_joints COMMAND tst_joints)
    set_tests_properties(tst_joints PROPERTIES ENVIRONMENT "QT_QPA_PLATFORM=offscreen")

    qt_add_executable(tst_declaredvalues
        tests/tst_declaredvalues.cpp
    )
    target_link_libraries(tst_declaredvalues PRIVATE box2d_qml_lib Qt6::Qml Qt6::Quick Qt6::Test)
    add_test(NAME tst_declaredvalues COMMAND tst_declaredvalues)
    set_tests_properties(tst_declaredvalues PROPERTIES ENVIRONMENT "QT_QPA_PLATFORM=offscreen")
endif()

install(TARGETS box2d_app
    BUNDLE DESTINATION .
    LIBRARY DESTINATION ${CMAKE_INSTALL_LIBDIR}
    RUNTIME DESTINATION ${CMAKE_INSTALL_BINDIR}
)
