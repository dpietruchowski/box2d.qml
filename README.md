# box2d.qml

Box2D v3 physics for QML. Worlds, bodies, shapes and joints are ordinary QML types, and every body is a `QQuickItem` that follows the simulation. You attach an `Image`, a `Rectangle` or anything else to a body, and it moves with it.

The repo includes a pinball game built entirely with it: flippers, bumpers, slingshots, a plunger, spinners, ramps, magnets and drop targets.

```qml
import Box2D

World {
    gravity: Qt.vector2d(0, 9.8)
    running: true

    Body {
        type: Body.Dynamic
        position: Qt.vector2d(0, -200)

        fixtures: [
            Fixture {
                density: 1.0
                shape: BoxShape { width: 50; height: 50 }
            }
        ]

        Image {
            anchors.fill: parent
            source: "box.svg"
        }
    }
}
```

A body works out its size from its fixtures, so the image above fills exactly the area of the box.

## What's available

- **Shapes:** `BoxShape`, `CircleShape`, `CapsuleShape`, `SegmentShape`, `PolygonShape`, and `Chain` for static outlines such as walls and ramps. A chain is one-sided: with y pointing down, list its points from left to right to make a floor
- **Joints:** `RevoluteJoint`, `DistanceJoint`, `PrismaticJoint`, `WeldJoint`, `WheelJoint`, `MotorJoint`, `FilterJoint`
- **Bodies:** static, kinematic and dynamic, with position, angle, velocity, damping and bullet mode exposed as QML properties
- **Collisions:** every body emits `beginContact`, `endContact` and `hit` (with the contact point, normal and approach speed), so game logic stays in QML
- **World settings:** gravity, time step, `subStepCount`, and `pixelsPerMeter` for converting between screen and physics units
- **Debugging:** `showShape` and `showBoundingBox` draw the physics shapes on top of the graphics

It's the successor of [qbox2d](https://github.com/dpietruchowski/qbox2d), which did the same for `QGraphicsScene`.

## Building

You need Qt 6 (Core, Quick), CMake 3.16+ and a C++20 compiler. Box2D and [app-libs](https://github.com/dpietruchowski/app-libs) come in as git submodules.

```bash
git clone --recurse-submodules git@github.com:dpietruchowski/box2d.qml.git
cd box2d.qml
cmake -S . -B build/Desktop-Debug -DCMAKE_BUILD_TYPE=Debug
cmake --build build/Desktop-Debug --parallel
./build/Desktop-Debug/src/box2d_app
```

The demo also builds for Android.

## License

MIT
