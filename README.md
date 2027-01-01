# Carnage Heart EXA • Japanese edition patches

**[Download v1.0.0 PRX](https://github.com/MakotoMiyakoshi/CarnageHeartEXA-Research/releases/download/v1.0.0/EXA-JP-v1.0.0-PRX.zip)** · [日本語 / English installation](tools/Install10.md) · [Live validation](tools/Validation10.md) · [Releases](https://github.com/MakotoMiyakoshi/CarnageHeartEXA-Research/releases)

日本語UMD版 ULJM05698 1.01 用。仰角・俯角、被弾判定枠、自動旋回を通常起動時に修正します。
旧版を外し、プラグインを有効にしてください。**旧ステートを読み込むと修正が消えます。**
ゲーム内セーブを使用してください。オフライン専用です。

Tested on Windows x64 PPSSPP Gold 2.0.2. Enable plugins and cold boot.
No debugger or scripts required to play. Do not stack fixes or load save
states. The release retains the validated v0.8 PRX byte for byte.
An existing v0.8 installation with the matching hash needs no replacement.

- ZIP SHA-256 `a596954c558f45ac02c925696b4a75dbb6916a69c9fda45557f2e2b32eb62814`
- PRX SHA-256 `4d4604573be864b22d00df93f01cb765bef421b4a981d606460f32cd32ac324f`
- [Release source](tools/prx08/combined.c) · [Build](tools/prx08/) · [Test protocol](tools/Validation10.md)
- [v0.4 debugger package](tools/Install04.md) and [its validation](tools/Validation04.md) are historical references.

## Evidence and open questions

- [Elevation and weapon coverage](tools/v02-notes.md) · [Depression and Chayka](tools/Depression.md)
- [Controlled projectile miss](tools/HitBoundary.md) · [Collision bounds](tools/Aabb.md)
- [Auto Rotate](tools/Rotation.md) is corrected in v0.4. [Mechanism and controls](tools/RotationFix.md).
- [Earlier findings and input preparation](tools/History.md) · [Body glossary](https://w.atwiki.jp/chex/pages/299.html) · [Weapon names](https://w.atwiki.jp/chex/pages/307.html)

Clone into `<project>/code/`. Game files, saves and raw captures stay private.

## TRACE adoption

TRACE v1.7.2 adopted 2026-12-31T10:16:55.7817272-05:00.
Baseline source snapshot 82067c8e575cda761cd045c66b620c98274f4800.
Reference environment for this work is Windows 11 x64 and PPSSPP Gold
2.0.2 x64. Existing studies are preserved as historical documentation.

<details>
<summary>Historical elevation-only releases and experiments</summary>

## Archived elevation-only patch 0.2

[Download ZIP](https://github.com/MakotoMiyakoshi/CarnageHeartEXA-Research/releases/download/v0.2.0-experimental/EXA-JP-Elevation-0.2.zip) · [日本語の適用手順](tools/Elevation.md) · [Validation and limitations](tools/v02-notes.md)

ZIP SHA-256 `6ccf143250298e228ed1b00572e34c09df0bce72b86262c61fc3b785cfad17b2`

For Japanese UMD ULJM05698 1.01 on Windows PPSSPP Gold 2.0.2 x64.
Use PowerShell 7.2+ in an isolated offline session. From the extracted
folder, check the build with `./Invoke-ExaElevation.ps1 -Port 43892`
at the pre-battle menu, then repeat with `-Apply`. Fully exit to reset.
Never save a patched state or use multiplayer.

The launch update now determines whether the original speed floor
would activate. The normal control retained the original deceleration
and matched over 63 updates. A separate spawn guard clears the marker
before the next projectile inherits the slot. See the validation
report for paired controls, stress fixtures and input requirements.

Historical 0.1 results follow. Use the 0.1 tag to reproduce those tests.

## Experimental JP runtime patch 0.1

[Download the experimental ZIP](https://github.com/MakotoMiyakoshi/CarnageHeartEXA-Research/releases/download/v0.1.0-experimental/EXA-JP-Elevation-0.1.zip) · [v0.1 instructions](https://github.com/MakotoMiyakoshi/CarnageHeartEXA-Research/blob/v0.1.0-experimental/tools/Elevation.md)

ZIP SHA-256 7843b3d2bc5148d63ce32d83fca1d565393598e6c082af7d801ac4383d0c5065

 Windows x64 PPSSPP Gold 2.0.2,
Japanese UMD ULJM05698 1.01, PowerShell 7.2+. Use an isolated offline
session with the local WebSocket debugger enabled. At a pre-battle menu
from the extracted folder run `./Invoke-ExaElevation.ps1 -Port 43892` to check the build.
Repeat with `-Apply` to install in RAM. Fully exit to reset. Do not save
a patched state or use this for multiplayer or replay verification.
A state load can replace the code. A failed write requires a fresh boot.
The installer checks game ID, revision and hashes of the update block
and three vector helpers. It derives relocated instructions from local
memory. No external game files are needed beyond the user's installation.

In the drag path, skip only the horizontal floor when the launch axis
has Y squared above 0.75. For a unit vector this means an absolute
elevation over 60 degrees, after spread. This decision is independent of
the current decelerated velocity. A command of exactly 60 can land on
either side of the boundary. The change applies to all rounds reaching
that path. It is not restricted to a weapon ID. The physical boundary
of all affected weapon types has not been established.

| Paired test | Launch | First displacement, original / patched | Observed 30 Hz updates |
| --- | ---: | ---: | --- |
| AP 76 | 76.051° | 62.716° / 76.067° | 57, vertical velocity unchanged |
| AP 60 | 59.722° | 59.748° / 59.748° | 60 bitwise identical |
| Argon 76 | 76.035° | 76.035° / 76.035° | 18 bitwise identical |
| Three concurrent rounds | −0.367°, +0.541°, −0.304° | unchanged | 27, 26, 29 bitwise identical |

Bitwise comparisons cover sampled previous/current position and velocity
records. They do not imply identical whole battles. The 60-degree AP test
crossed into the speed floor on update four. Its prior regression is gone.
The installer also reproduced the high AP correction and refused a second
application. Extreme depression, pellets, splits, unusual speed modifiers,
long flights, other builds and hardware remain unverified. Changed hits can
desynchronize replays and multiplayer.

For private replication, reload the same pre-shot state before each run,
with the Rusty Nail setup in the historical notes. Use the local package helper named
Capture-ElevationPair.ps1 with -OutputDirectory pointing outside the repo,
-Node set to the live first projectile node (16 bytes before the previous
position), -Trial set to a label with suffix 0 for original or 1 for
patched, and -Test only for suffix 1. The helper restores the original
block after the trial. Use normal (60 AP, 60 steps, 24500 us), ap76long
(76 AP, 57 steps, 33000 us), bm76 (76 Argon, 18 steps, 33000 us). Supply counts via -Steps and time intervals via -Interval.
Node addresses were 0x094ECEF0, 0x094EF2F0 and 0x094ECEF0 respectively
in these allocations. Do not assume fixed addresses in new runs. Run
the numbered elevation validator with the private directory as its sole
argument. Python 3.9+ standard library. No random draws in analysis.
Exact reproduction requires the private starting states and captures.
The patch module SHA-256 is 6f30d2ed263cbdfd2dad794468a52a25dbef5518a1b6fc6a511ee72517e12c69. No independent hardware or native build comparison was performed.

Two acquisition attempts timed out and an initial 60-degree pair missed
update 27. All three were excluded. The 76-degree AP test requested 60
steps and observed 57 consecutive active steps. No later steps are scored.
The three near-horizontal rounds are secondary observations in the same
fight. No population miss rate or universal compatibility is claimed.


## Cross-weapon validation of v0.1

Same isolated JP setup and released patch, Rusty Nail W1 directional
fire. The prediction was that rounds sharing the drag path would improve
above the gate, with pellets classified after spread and fragments
requiring separate checks. Paired trials reloaded the same private
pre-shot state. Each row pairs the same first-update time, owner zero,
projectile type, pool slot and exact birth vector. Primary origins must
match. All 16 fragment origins moved with their corrected parent.
The shorter preliminary burst window is excluded to avoid double counting.

| Command and ammunition | Observed | Selected and improved | Max selected error (degrees) |
| --- | ---: | ---: | ---: |
| 76° 185 mm cannon | 1 | 1 | 0.0141 |
| 76° F8 | 8 | 8 | 0.0281 |
| 76° F10 | 10 | 10 | 0.0317 |
| 76° F12 | 12 | 12 | 0.0257 |
| 76° Molecule Explosive parent | 4 | 4 | 0.0204 |
| 76° fragments | 16 | 9 | 0.0385 |
| 60° F8 | 8 | 4 | 0.0355 |

Errors are absolute differences between launch elevation and the first
measured displacement angle. Maxima are rounded up. All 48 selected
projectiles improved. All 11 others retained their initial velocity
vectors. The largest residual was an unselected F8 pellet at 58.09546°
that traveled at 57.38976° in both runs. The angle-only gate can miss
cases. This does not determine the cause of that residual. No universal
threshold, population frequency or full-flight equivalence is claimed.
The 59 observations include correlated pellets and fragments.

For replication, use tools/Capture-WeaponWindow.ps1 with -Interval 24500,
-OutputDirectory outside the project and -Trial equal to the label plus
0 for original or 1 with -Test for patched. Use -Steps 34 for c185 and
f8, 32 for f10, f12 and f8low, 104 for burst. Restore before each run.
The first projectile pool must be in the 128 KiB window at 0x094e0000.
Each birth must have age 1/30 s. The numerical validator takes the
private directory as its sole argument and checks displacement against
velocity/30 within 0.0001 game units. No game data is distributed.

## 300-second endurance pair

Six Rusty Nails, 550 F8 shells each, W1 directional fire at +60°.
Both runs reached a draw with all six surviving at 100% team durability.
Both used the same private checkpoint at the start of a 300-second test.
The debugger sampled the full pool about once per second during continuous
execution, with no cursor edits. Japanese UMD 1.01 and PPSSPP Gold 2.0.2.

| Metric | v0.2 | Original |
| --- | ---: | ---: |
| Samples with live rounds | 305 | 304 |
| Highest sampled occupancy | 275 | 272 |
| Slots observed | 1280 | 1280 |
| Observed cursor wraps | 18 | 18 |
| Same-shot marker checks | 50452 | 50198 |

No observed freeze, occupancy discrepancy, invalid marker, marker change
within a tracked flight or nonfinite position, axis or velocity. The
patched run included 4202 observations of a marked slot later seen with
a different unmarked round. Counts are sampled, not exhaustive. Equal
outcomes do not establish equal trajectories or long-term stability
outside this fixture. Draw screens were verified locally.

Restore before each arm. Use tools/Capture-Endurance.ps1 with -Duration
305, -Trial allp with -Test and allc without it. This capture assumes
the same pool location. Run the endurance validator on their parent
directory. The pool was released on the results transition. The script
verified the original update block after restoration. Earlier setup
attempts excluded a debugger screenshot error, an allocation mismatch
and two early victories with different rosters. No partial run counted.

</details>
