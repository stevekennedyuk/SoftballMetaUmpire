# Architecture

## Current data flow

```mermaid
flowchart LR
    Controls[Pitch lab controls] --> Judge[PitchJudge: synthetic metric path]
    Judge --> Phone[Phone zone diagram]
    Judge --> Renderer[HUDRenderer: labelled test image]
    Renderer --> Display[GlassesController / Meta display]
    Camera[Meta glasses camera] --> Controller[GlassesController / frame preview]
    Controller --> Preview[Phone camera preview]
```

The camera preview and judging paths are deliberately separate. No real camera
measurement is used to claim a ball or strike in this version.

## Source map

| File | Responsibility |
| --- | --- |
| `App/SoftballMetaUmpireApp.swift` | SwiftUI entry point, tabs and registration URL callbacks |
| `App/PitchLabView.swift` | Synthetic pitch controls, locally saved ball/zone settings and phone diagram |
| `App/GlassesView.swift` | Registration, session, camera-preview controls and errors |
| `App/GlassesController.swift` | Meta SDK setup, device selection, session lifecycle, camera permissions/frames and display submission |
| `App/HUDRenderer.swift` | 600×600 diagnostic image, labelled as simulation without field alignment |
| `Sources/UmpireCore/PitchJudge.swift` | Metric geometry, ball sizes, arc assessment and uncertainty rules |
| `Tests/UmpireCoreTests/PitchJudgeTests.swift` | Geometry and rules tests independent of glasses hardware |
| `App/Info.plist` | Callback scheme, SDK Developer Mode configuration and network/Bluetooth usage descriptions |
| `App/SoftballMetaUmpire.entitlements` | Wi-Fi/hotspot/keychain capabilities for device provisioning |
| `Package.swift` | Standalone Swift package for geometry tests |

The Xcode target compiles the geometry source directly. The Swift package tests the
same source without linking the iOS SDK or Meta dependency.

## Coordinate and ball model

The plate is fixed in world coordinates: x is lateral, y runs from pitcher to catcher,
and z is height above ground. Metres are used throughout. The batter determines the
vertical limits, while the five-sided plate determines the horizontal footprint.

BBH uses nominal 12-inch circumference, SBH nominal 11-inch circumference. Both sizes
are available before each batter, including games using both. The selected enum is
stored locally and used to compute radius as circumference divided by 2π. The same
radius drives geometry, the phone diagram and the HUD test image.

The engine minimises squared distance from each continuous line segment of the
ball-centre path to the convex plate prism. Intersection includes the sphere's radius.
This avoids requiring the centre of the ball to enter the zone and avoids checking
only sampled points or a single front plane. Future trajectory fitting must include
curve approximation error within its positional error bound.

The engine returns uncertain for invalid data, interrupted coverage, unverified
legality or ambiguous boundary geometry. The caller must verify a complete track
from before the front edge until beyond the rear point, accounting for ball radius
and error. A real system must establish this evidence; the simulation supplies it.

## Meta integration

The app configures DAT once, retains the display-compatible device selector and waits
for the session and display to become ready. Session setup times out after 15 seconds.
Registration callbacks are forwarded only when they match the app scheme and Meta's
callback query item. Camera permission is requested explicitly before camera startup.

Listener tokens stay alive while in use. Session/camera generation identifiers reject
queued callbacks from an earlier connection. Session pauses and failures tear down the
connection; camera pauses and failures stop the preview. Camera images are decoded
before the main-actor UI update. There is no recording or image upload pipeline.

App background-mode declarations follow the SDK setup but do not prove sustained
video processing with the phone locked. That is an acceptance test for physical devices.

## Work required for automatic calls

1. Establish camera timing, intrinsics and plate pose in metric coordinates.
2. Detect and track the ball across frames with explicit occlusion/gap handling.
3. Fit a physically plausible 3D trajectory and quantify its uncertainty.
4. Establish the batter's natural-stance shoulder/knee limits.
5. Assess the full pitch arc and additional delivery/contact requirements.
6. Validate against independently measured ground truth before connecting to live calls.
7. Establish eye/camera/display calibration and whether the hardware supports an
   adequately aligned outline within the display's visible region.

These are unresolved research and implementation tasks, not features hidden behind
the current simulation controls.
