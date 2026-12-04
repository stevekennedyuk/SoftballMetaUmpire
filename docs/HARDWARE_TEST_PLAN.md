# Hardware validation plan

No physical glasses tests have been performed yet. Record actual results rather than
treating successful compilation or simulated calls as evidence of tracking accuracy.

## Equipment and run record

Use Meta Ray-Ban Display, its Neural Band, a compatible iPhone with Meta AI, and a
development-signed build. Record iPhone model/iOS version, glasses firmware, DAT version,
app commit, lighting, selected ball circumference and session duration for every run.

For tracking validation, also use an independent calibrated reference system to measure
ball location. Annotated monocular video alone does not establish metric 3D accuracy.

## Connection and display

| Test | Expected observation |
| --- | --- |
| Register with Meta AI | Registration callback returns to the app; errors are visible |
| Connect display | Display reaches ready state or reports failure/timeout |
| Send pitch-lab image | Visible SIMULATION label, selected circumference and matching zone diagram |
| Switch BBH/SBH | Phone and next transmitted HUD image use the selected ball size |
| Close/fold or remove glasses | State transition is surfaced; stale preview/call state is not treated as current |
| Reconnect | A fresh session works without receiving old frame callbacks |
| Deny permission | Camera does not appear active; denial is explained |

## Camera and pocket operation

Confirm the camera preview updates with the display connected, then record timestamped
frame arrivals while changing each condition independently:

- Put the unlocked phone in a pocket.
- Lock the phone and leave it locked for an extended session.
- Background the app, then return to it.
- Interrupt or lose the glasses Wi-Fi link and restore it.
- Move the umpire's head while keeping the plate in view.
- Run a representative game-length session and record battery and thermal behaviour.

Measure frame intervals, gaps, sustained resolution/rate, capture-to-phone delay and
phone-to-visible-HUD delay. Detect suspension and recovery explicitly. The iPhone's
physical location in a pocket and its operating-system lock/background state are
different conditions and need separate results.

## Geometry and tracking acceptance

After a real detector and metric tracker exist, collect independently labelled pitches
covering both ball sizes, both batter sides, varied natural stances, legal/illegal arcs,
clear misses, grazing boundaries and entry later over the plate. Include catcher/batter
occlusion, motion blur, shadows, backlighting and head movement.

Report positional errors at plate entry and throughout the zone, call agreement,
false-strike/false-ball rates, uncertain decisions, missing tracks and latency. Break
results down by ball size and conditions. Choose numerical acceptance thresholds before
running the evaluation; none have been established or met by this prototype.

## Optical alignment

Use an independently measured plate/zone fixture. Test outline drift after head rotation,
translation, glasses movement on the face and changed stance. Measure eye-to-camera
parallax and whether the full zone can be displayed at the umpire's working distance.
A diagram that appears correctly in the display is not evidence of field alignment.

If adequate alignment cannot be established on this model, retain a diagram/result-panel
design and document that limitation rather than presenting an inaccurate field overlay.
