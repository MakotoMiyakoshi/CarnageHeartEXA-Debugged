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

## 3D confirmation on Japanese UMD v1.01

The first projectile record already diverges from the pre-shot mount at
76 degrees for Tungsten AP. It follows the mount at 60 degrees.
Argon beam follows the mount in both cases. The experiment was performed
in Windows x64 PPSSPP Gold v2.0.2 using a Rusty Nail, weapon 1, azimuth zero,
and a one-round Directional Fire command.

| Weapon | Command | Pre-shot mount | Birth transform axis | Initial velocity elevation | Velocity minus pre-shot mount |
|---|---:|---:|---:|---:|---:|
| Tungsten AP | 60° | 60.000° | 59.612° | 59.638° | -0.362° |
| Argon beam | 60° | 60.000° | 59.891° | 59.891° | -0.109° |
| Tungsten AP | 76° | 76.000° | 75.888° | 62.699° | -13.301° |
| Argon beam | 76° | 76.000° | 76.079° | 76.079° | +0.079° |
| Tungsten AP, fresh process repeat | 76° | 76.000° | 75.921° | 62.703° | -13.297° |

XYZ velocity at first observation, in game coordinate units per second
with positive Y up:

| Weapon and command | X | Y | Z |
|---|---:|---:|---:|
| Tungsten AP, 60° | -0.046342 | 241.207550 | -141.300125 |
| Argon beam, 60° | +0.067906 | 415.236572 | -240.786835 |
| Tungsten AP, 76° | -0.699135 | 271.222626 | -139.991959 |
| Argon beam, 76° | +0.697861 | 465.901123 | -115.478653 |
| Tungsten AP, 76° repeat | 0.733235 | 271.262329 | -139.991745 |

### Capture and validation

Use a fresh local PPSSPP process and an isolated memstick. Configure the
Rusty Nail in the first friendly slot of the same operation test and put
the single Directional Fire chip immediately below START, before RETURN.
Configure 100 rounds in slot 1, then select the desired weapon and angle
in the editor. Save a private state at the operation-test menu with the
cursor on the first entry. The game data and private state remain local.
The memory layout was identified for this setup and is not guaranteed
across game revisions or different allocations.

From the menu, the capture helper can issue the inputs below. Use a
directory outside the version-controlled tree for the memory captures.

    & .\tools\Capture-LaunchMemory.ps1 -OutputDirectory <private-path> -Trial t60 -Buttons up,circle,left,circle,select,select,select,select,select,select,select

Run the other cases with trial identifiers b60, t76, b76r, and t76r.
The original t76 capture read full PSP user RAM during discovery. The
analysis accepts either that local format or the two smaller windows
from the capture helper. Timing is in emulated microseconds. The default
window brackets the first shot in the tested checkpoints, and the
analysis rejects captures that do not bracket it.

    python .\p0300_measure_launch_vectors.py <private-path>

The mount axis was identified in the model transform immediately before
birth. On the first live projectile sample, it closely agrees with the
record's preserved launch transform; the second transform agrees with
the velocity. The next 30 Hz position update matches the velocity
integration within 0.000004 game units across these five captures.
An identical JSON result was reconstructed from the same captures.
The high-angle tungsten discrepancy was reproduced after a fresh
emulator launch with the same saved test setup.

This confirms the reported steep-angle discrepancy in the tested
emulator and game revision. The loss in elevation is present at first
observation of projectile birth. These runs leave the exact threshold,
initialization instruction, negative angles, and hardware behavior
open. The game RNG was not explicitly seeded.
