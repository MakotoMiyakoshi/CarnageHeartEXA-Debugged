# Carnage Heart EXA • Japanese compatibility research

Clone into `<project>/code/`. Private recordings and game data remain local.
[Earlier findings and input preparation](tools/History.md)

## Experimental JP runtime patch 0.1

[Download the experimental ZIP](https://github.com/MakotoMiyakoshi/CarnageHeartEXA-Research/releases/download/v0.1.0-experimental/EXA-JP-Elevation-0.1.zip) · [日本語の適用手順](tools/Elevation.md)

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


## TRACE adoption

TRACE v1.7.2 adopted 2026-12-31T10:16:55.7817272-05:00.
Baseline source snapshot 82067c8e575cda761cd045c66b620c98274f4800.
Reference environment for this work is Windows 11 x64 and PPSSPP Gold
2.0.2 x64. Existing studies are preserved as historical documentation.
