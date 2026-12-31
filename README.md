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

## p0400 - Do the posed boxes fit inside the stored outline?

This is a retrospective analysis of the original p0300 Tungsten 76-degree
trial on Japanese UMD 1.01, PPSSPP Gold 2.0.2. Reference implementation
[PR 291](https://github.com/ComfyShorts/Carnage-Heart-EXA-Decomp/pull/291)
was read at [67f87167](https://github.com/ComfyShorts/Carnage-Heart-EXA-Decomp/blob/67f87167ea19bb81797f62986831df7e1c0eb0a2/src/game/battle_sim.c#L6714).
No native build was used.

    python p0400_audit_pose_bounds.py <private-capture-directory>

Requires the full t76-ram-23.bin through t76-ram-36.bin, each starting at
0x08800000 for 0x1800000 bytes. Reduced p0300 captures lack these fields.
The six object and transform pointers are specific to this allocation.
For a new allocation relocate them and require the center checks to pass.
The local p0400_audit_pose_bounds/bounds.json contains a SHA-256 over
the ordered inputs and per-unit statistics. Keep captures private.

For rotation R (columns are the local axes in world coordinates) and
local half sizes h, the exact projected half extent on world axis i is
sum_j abs(R_ij) h_j. The upstream outline uses h_i sum_j abs(R_ji).
Both use the same transformed centers. Unequal dimensions and rotations
can produce undercoverage on one axis and overcoverage on another.

- 6 OKEs x 14 samples, including repeated poses from one trial.
- 1,190 single-box bone center checks, maximum distance 0.00000392.
- 504 stored outline coordinates, maximum absolute PR 291 prediction
  error below 0.0000106 game units (analysis tolerance 0.0001).
- All 84 snapshots had at least one box extending beyond the outline.
  Maximum one-axis excess was 0.7404001 game units. Each had an interior
  point at 99% of a center-to-corner vector beyond a face by over 0.0001.
  A line through that point parallel to that face misses the outline.

These measurements establish a geometric exclusion mechanism. They do
not measure the probability of a miss or show that a real shot traversed
the excluded region. Testing flinch script restart (PR 197) requires a
separate sequence of impacts. No game memory was modified.

## p0500 - Horizontal segment exclusion test

    python p0500_test_horizontal_segments.py <private-capture-directory>

Run p0400 first. This deterministic offline test checks the input digest
against p0400. It samples every other capture (23, 25, ..., 35), six OKEs
each, retaining repeated poses. No random draws. Local per-sample output
is p0500_test_horizontal_segments/segments.json.

Each synthetic horizontal segment spans the posed object along world Z
with one extra unit at each end. X and Y are on a 0.1-unit grid centered
on the stored outline midpoint. A local slab intersection requires a
0.001-unit inward margin on every face. Each accepted segment has an
interior midpoint check and counts once per OKE/sample. Compare the
segment bounds with the measured outline, requiring separation above
0.001 to count a rejection. Control uses the full projected extents.
Removing an initial per-box projected range optimization reproduced
the identical output.

| OKE/sample pairs | Detailed intersections | Stored outline exclusions | Full projection exclusions |
| ---: | ---: | ---: | ---: |
| 42 | 97359 | 857 | 0 |

All 42 pairs had exclusions. This is a geometric test of the broad
phase described by PR 291 on measured Japanese poses. These synthetic
lines are not in-game shots. No inference about gameplay frequency,
terrain, damage, shooter immunity or flinch behavior follows.

## p0600 - Live battle segment matching

Windows PPSSPP Gold 2.0.2, ULJM05698 1.01, isolated p0300 Tungsten
60-degree ready state. Upstream comparison remains 67f87167. The battle
uses unmodified game AI. RNG state was not locked. For a fresh trial use
the p0300 setup with the debugger paused at the same menu or running there.

    & .\tools\Capture-Battle.ps1 -OutputDirectory <private> -Trial c -RamFirst 12 -CaptureSteps 400 -Buttons up,circle,left,circle,select,select,select,select,select,select,select
    python p0600_trace_battle.py <private> c:388

Each tag needs a fresh name. Captures are private, allocation-specific
and ordered as RANGES. If stepping overruns, the tool pauses again.
Analysis accepts only adjacent samples 33000-34000 emulated us apart,
a continuing owner and slot, matching endpoints within 0.0001 and
nonzero travel. It observes the first 400 slots only. First-step hits,
inactive records and discontinuities are outside this test.

The initial trial a interrupted on a stepping timeout. Its data were
excluded. Trial b resumed the same ongoing fight after an unobserved
interval with no buttons, RamFirst 0 and CaptureSteps 460. Reprocess
using b:460. The published helper adds a filename guard. Output JSON
includes a digest over timestamp lines and uncompressed private samples.

Trial b recorded 460 samples, 454 usable intervals and five gaps.
Of 4313 tracked segments, 18 carried type 1 unit impacts. All 18
matched the current posed box index, entry fraction within 0.0001 and
world impact point within 0.001. Motion and damage are separately
recorded. Zero observed broad-phase misses met the continuation test.

For a candidate require no impact record, another living OKE with stable
HP, detailed intersection duration over 0.0001 of the step and a stored
outline separated from the segment bounds by over 0.001. The local
confirmed list additionally requires another continuous sample of the
projectile and stable HP. These are observational candidates only.
A match does not isolate all possible game rules or prove causality.

## p0700 - Does the same flinch restart on a second impact?

    python p0700_measure_reactions.py <private> b c

Requires matching p0600 outputs and captures. The script verifies the
capture digest, deduplicates target/update pairs and measures consecutive
script duration from the impact until a transition. Missing or incomplete
windows yield null. The marker at unit +0xb684 is an empirical correlate
of script entry. It alone cannot establish a restart. The height channel
is bone zero center Y. Comparison is with [PR 197](https://github.com/ComfyShorts/Carnage-Heart-EXA-Decomp/pull/197).

Trial c used the p0600 command above. Of 388 samples, 382 intervals were
usable and five were gaps. All 22 recorded unit impacts among 4139
eligible segments matched. No continued pass-through met the screen.
Trials b and c together had 28 entries into scripts 0x57-0x5a, four
same-flinch impacts and eight other impact observations.

In c, slot zero had isolated 70 HP losses at indices 139 and 231.
Both started script 0x57 for 12 updates. At 303 another 70 HP loss
started 0x57. At 310 the unit lost another 70 HP with 0x57 still
active. The entry marker returned from 0 to 2 and the height rose
back to its initial level over three updates. The same descending
height sequence repeated seven updates later. Script 0 resumed at
322. Continuous duration was 19 updates, exactly 7 + 12. This supports
same-script restart in the Japanese game for this observed pair.
The smaller 2 HP repeat impacts at 56, 81 and 116 on slot five left
the marker below 2 and the flinch ended 3, 8 and 4 updates later.
This does not establish a damage threshold or a universal reaction.
No native replay, hardware run or forced RNG seed was used.

## p0800 - Reversible elevation experiment

ULJM05698 1.01, isolated Windows PPSSPP Gold 2.0.2. This experiment
uses the Japanese game directly. No native port change. The local
debugger temporarily set the horizontal speed floor factor from 0.5
to zero in the projectile update path. A digest guard checked the
surrounding code before intervention and after restoration. The test
changes a shared in-flight rule. It is unsuitable as a general fix.

Each pair used the same private pre-shot checkpoint, unmodified first,
then the intervention. Matching first-update time, position and birth
axis are required. The first displacement was measured independently
of velocity. Five 30 Hz steps were checked against velocity and for
endpoint continuity within 0.0001 units. A final untreated replay of
x76 matched the original five sampled records after restoration.

| Command and round | Birth axis | First step baseline | First step test | First changed update |
| --- | ---: | ---: | ---: | ---: |
| 76 deg Tungsten AP | 76.051 | 62.716 | 76.067 | 1 |
| 60 deg Tungsten AP | 59.722 | 59.748 | 59.748 | 4 |
| 76 deg Argon beam | 76.035 | 76.035 | 76.035 | none through 5 |

The high AP first horizontal speed fell from 139.994 to 67.336.
Vertical velocities matched throughout each pair. The observed loss
of elevation is causally sensitive to the horizontal speed floor.
A single universal cutoff angle has not been demonstrated. Even a
normal launch can decelerate into the floor. At 60 degrees the
fourth update already changed. Negative elevations, other weapons,
long flights, replay compatibility and hardware remain untested.

    python p0800_verify_elevation.py <private> x76 pa60 pb76

The offline verifier accepts private JSON files with suffixes 0 and 1
for baseline and intervention, plus reset76.json. Each has a boolean
test and a rows array. Fields per sample are us (emulated microseconds),
age (seconds), axis (birth direction), v (velocity), p and q (successive
positions), vectors in game XYZ order. Local output is
p0800_verify_elevation/summary.json. The verifier checks recorded
results only. The transient intervention and captures stay private.
Two initial setup attempts yielded no usable shot and one later
stepping attempt timed out. Relocating the projectile pool resolved
the capture mismatch. Those attempts are excluded from the table.
