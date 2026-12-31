# Carnage Heart EXA elevation investigation

This project investigates the reported steep-angle projectile discrepancy in
the Japanese UMD release (ULJM05698, game version 1.01) using Windows x64
PPSSPP Gold v2.0.2. The original game and PPSSPP are independent inputs.

Clone this repository into the TRACE project's `code/` directory. Supply your
own Japanese UMD ISO and the Windows x64 PPSSPP Gold v2.0.2 executable with its
adjacent `assets/` directory. The boot check validates both SHA-256 hashes and
generates its own JSON result. Use PowerShell 7 on Windows:

    & .\p0100_verify_boot.ps1 -Emulator <local-exe-path> -Iso <local-iso-path>

The Windows application debugger is transient and may listen on all
interfaces. Run the check on a trusted or isolated network. It closes its own
emulator process when done.

## Preliminary observations

The WebSocket boot check completed from a fresh emulator launch. The debugger
reported the expected game revision and an executing CPU. This verifies a
single TRACE stage; no reference-output comparison is claimed.

In an exploratory battle, a Rusty Nail used Directional Fire at azimuth 0
and elevation 76 degrees, with one shot requested from weapon slot 1.
Tungsten AP and Argon beam each consumed one round in separate runs. The
requested angle was confirmed in the chip editor. Muzzle angle and initial
projectile velocity were not measured. The observations do not establish the
reported defect or its threshold.

Relevant background:
[EXA community report](https://w.atwiki.jp/chex/pages/296.html),
[PPSSPP v2.0.2 debugger](https://github.com/hrydgard/ppsspp/blob/v2.0.2/docs/WebSocketDebugger.md),
and [TRACE v1.6.1](https://github.com/MakotoMiyakoshi/Topologically-Ranked-Analysis-Convention-for-Execution-TRACE/blob/main/TRACE_Rulebook.md).

## Screen-space comparison at 76 degrees

Both trials used Rusty Nail, weapon slot 1, azimuth 0, elevation 76,
and one round requested. The Argon trial changed only the slot's weapon
configuration relative to the restored Tungsten test setup. Native
1440 x 816 debugger captures were sampled at about 16.7 ms of emulated
time around the first shot. The ammo display showed 99 in both selected
frames and the battle timer showed 119.5 s. The source frames stay local.

Fit the color-selected tracer centerline against screen vertical with
the PowerShell measurement script. Pass the Tungsten and Argon PNG paths
as its two parameters. The fixed crops and color masks are specific to
this pair of frames. The measurements were 10.916 degrees for Tungsten
(11 rows) and 4.344 degrees for Argon (59 rows), a difference of 6.572
degrees in screen space. Rerunning on these same inputs reproduced the
JSON byte for byte.

The two traces differ in projection. The measurement does not recover
world-space muzzle or projectile directions, and cannot distinguish
weapon-specific rendering, projectile spread, and the reported angular
defect. No below-threshold reference shot or PSP hardware result has been
measured. The v2.0.2 capture sessions did not set a game RNG seed or
independently verify the CPU backend.
