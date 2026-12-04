# SoftballMetaUmpire — iOS umpire research prototype

Native SwiftUI app for Meta Ray-Ban Display and an iPhone. Minimum iOS 17.2.
Meta Wearables DAT is pinned to 1.1.0. No cloud inference service or API key is used.

An independent research prototype; not affiliated with Meta or WBSC.

## Documentation

- [Architecture and source map](docs/ARCHITECTURE.md)
- [Hardware validation plan](docs/HARDWARE_TEST_PLAN.md)
- Setup, rule assumptions and build/test commands are below.

## Current behaviour

- Pitch lab: adjustable batter knee/back-shoulder heights, ball position, pitch apex,
  measurement error and interrupted tracking; clearly labelled synthetic taken pitches.
- Ball selector: 12-inch circumference for BBH (big ball hitter) and 11-inch for
  SBH (small ball hitter), remembered
  locally and applied to both judging geometry and phone/HUD diagrams. Select the
  appropriate ball before each batter where a game uses both sizes.
- Local geometry engine: checks a spherical ball against the volume above the actual
  pentagonal home plate, along continuous piecewise-linear paths. It includes the
  ball's radius and abstains on ambiguous boundary measurements or incomplete tracks.
- Meta integration: SDK configuration, registration callbacks, compatible display-device
  selection, timed session setup, camera permission and preview, HUD image submission,
  disconnect/error handling and rejection of stale callbacks.
- HUD test: a labelled 600×600 zone diagram, with no optical alignment to the field.
- Batter demo heights persist locally. Camera frames are previewed in memory only;
  no recording, upload or training is performed.

**This version does not detect or judge real pitches.** There is no trained detector,
metric plate calibration, automatic batter measurement, monocular 3D reconstruction,
or optical field overlay. Camera preview is not connected to the geometry engine.
SDK integration compiles, but physical glasses, screen-lock operation and runtime UI
have not been tested. The simulator was not launched during initial verification.

## Open and run

1. Open `SoftballMetaUmpire.xcodeproj` in Xcode 26.4 or newer (verified with Xcode 27.2).
2. Let Swift Package Manager resolve Meta's public SDK. Choose scheme `SoftballMetaUmpire`.
3. Run on an iOS simulator for the pitch lab. A simulator cannot validate the optical HUD.
4. For glasses testing, set your own bundle identifier and Apple development team.
   Retain the app's Hotspot Configuration, Access Wi-Fi Information and keychain
   entitlements. Xcode may require provisioning these capabilities on your account.
5. On the iPhone, install Meta AI, pair the glasses, update their firmware, and enable
   Developer Mode. This project's MetaAppID is `0` for the SDK's Developer Mode flow.
   Production release requires your own Wearables Developer Center app credentials
   and release-channel setup; they are deliberately absent from this repository.
6. In the app's Glasses tab, choose Register with Meta AI. Complete the Meta flow and
   return to the app. Connect the display with glasses powered on and worn. If no
   eligible device is found, check its connection and firmware, then retry.
7. Choose Start glasses camera preview and grant the requested camera, Bluetooth,
   local-network and Wi-Fi permissions. Confirm frames update on the phone.
8. In Pitch lab, choose Send simulation to glasses. Confirm the display says
   SIMULATION and NO FIELD ALIGNMENT. Disconnect when finished.

Meta's documented camera stream uses the glasses' Wi-Fi network; display control uses
Bluetooth LE. The requested stream is raw, high resolution, 30 FPS; the SDK can reduce
quality under bandwidth constraints. Marketing recording specifications do not guarantee
those frame rates or resolutions for the live SDK feed.

## Rules and geometry assumptions

The selected rule profile is **WBSC 2026–2029 slow pitch**, not a USA Softball profile.
They are separate rulebooks and must not be treated as interchangeable.

- WBSC 5.1.40: the vertical zone follows the batter's natural-stance back shoulder
  and knees; its footprint remains above home plate.
- WBSC 5.4.3: for a taken legal pitch, intersection by any part of the ball matters;
  ground/plate contact and other rule effects also matter.
- WBSC 4.3.7(i): apex is 1.83–3.65 m above ground (6–12 ft).
- Ball circumference is selectable: nominal 12-inch for BBH and 11-inch for SBH,
  per the requested competition setup. Radius is circumference divided by 2π,
  approximately 48.51 mm and 44.47 mm respectively. Real tracking must calibrate
  the actual ball and account for measurement tolerances.

Source: [WBSC 2026–2029 slow-pitch rulebook](https://static.wbsc.org/uploads/federations/8/cms/documents/e765975d-2cf3-163e-22aa-87b143905ba0.pdf).

Coordinates are metres: x lateral to the plate centre, y from pitcher to catcher,
z above ground. The front edge is y=0, the rear point y=0.4318. The zone is a vertical
prism above the five-sided plate, not a flat rectangular plane. The HUD's rectangle is
only a front-view schematic.

The engine accepts a complete, calibrated piecewise-linear ball-centre trajectory and
a bounded positional error. A future tracker must include curvature/interpolation error
in that bound, establish timestamps and coverage, and verify pitch legality. These
requirements cannot be inferred from two image points. The synthetic lab explicitly
assumes other delivery requirements are legal; it is not a complete softball rules engine.
Swings, contact, interference and administrative calls remain outside this engine's scope.

## Verification

Passed during initial development:

- iOS Simulator compile against Meta DAT 1.1.0, code signing disabled.
- 15 Swift Testing tests: centre/outside/edge pitches, uncertain boundaries, incomplete
  and obscured tracks, invalid data, illegal/unknown pitch legality, entry behind the
  front edge, tapered rear plate geometry, WBSC arc limits, circumference conversion
  and a grazing pitch whose call changes with ball size.

Run the geometry tests from this directory:

```sh
swift test
```

Compile the iOS app:

```sh
xcodebuild -project SoftballMetaUmpire.xcodeproj -scheme SoftballMetaUmpire \
  -sdk iphonesimulator -destination 'generic/platform=iOS Simulator' \
  CODE_SIGNING_ALLOWED=NO build
```

## Next hardware milestone

Measure simultaneous camera/display behaviour and capture-to-display delay. Test whether
camera frames continue while the iPhone is pocketed, locked or backgrounded; background
mode declarations alone do not establish sustained execution. Check thermal behaviour,
battery, missed frames and recovery after network loss. A pause must invalidate pending
pitch observations and any displayed call.

Then collect ground-truth-labelled slow-pitch footage and implement plate pose, ball
detection, temporal tracking and metric trajectory fitting. Quantify positional errors,
abstention rate and call accuracy across head movement, lighting and catcher occlusion.
Separately establish camera intrinsics, eye-to-camera offset, display projection and
whether the SDK/display can support a plate-aligned outline within its visible region.
Until these measurements succeed, a field-aligned box and reliable automatic calls
remain unproven on this hardware.

SDK reference: [Meta Wearables Device Access Toolkit for iOS](https://github.com/meta/meta-wearables-dat-ios).
The SDK is resolved from Meta's repository rather than redistributed here; its own
licence and developer terms apply to that dependency.
