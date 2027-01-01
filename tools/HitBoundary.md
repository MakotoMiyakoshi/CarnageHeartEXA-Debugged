# Japanese hit detection: a live F8 boundary experiment

**One F8 pellet crossed the interior of a posed part and kept flying
without a registered hit in an intervention trial.** This was observed
in the running game after changing the horizontal position of that one
pellet. The unmodified observational runs did not yield a confirmed
spontaneous pass-through.

## Setup

Japanese UMD ULJM05698 1.01, isolated Windows PPSSPP Gold 2.0.2 x64.
No elevation patch. Six Rusty Nails, three per team, each firing W1 F8
at azimuth 0° and elevation 0° in the 180 m operation-test field.
No game executable or saved game was edited. No fixed RNG seed was
imposed. The paired arms reloaded the same private pre-fire checkpoint.

The comparison is motivated by [upstream PR 291](https://github.com/ComfyShorts/Carnage-Heart-EXA-Decomp/pull/291).
At [89e85f50](https://github.com/ComfyShorts/Carnage-Heart-EXA-Decomp/blob/89e85f50fb6caee44597a58aed76965ea8f52504/src/game/battle_sim.c)
the port checks the step's axis-aligned bounds against the stored OKE
outline before testing each posed box. That outline can exclude part
of a rotated box. This is a compatibility result for the Japanese
game. No native port build or physical PSP was tested.

## Observational screen

Two consecutive recording windows, h and j, used no memory writes.
The screen required a continuing owner, slot, age and endpoints across
33–34 ms sample intervals. The 77,270 eligible pellet segments included
84 unit impact records. All 84 reproduced the recorded part and entry
fraction within 0.0001. No qualifying unreported crossing followed by
continued flight was found. The screen excludes shooter, dead targets,
other impact types, untracked births, discontinuities and distant
segments. It cannot estimate a miss rate. Paused debugger samples need
not coincide with the exact end of a simulation step.

## Controlled test

The h recording identified a shot near the positive X face of target
slot 4. For three replays the debugger changed only the X position of
pellet 7 in its three current-position fields before sample 15. Neither
its velocity nor any target parameter was written. Positive gap means
that the swept segment bounds remain outside the stored outline.
Units are simulation coordinates. Part and slot indices start at zero.

| Run | X shift | Gap at 15 | Gap at 16 | Pellet 7 result |
| --- | ---: | ---: | ---: | --- |
| h | 0 | — | — | Hit part 5 at 16 |
| inside | +1.714865 | −0.02000 | retired | Hit part 11 at 15 |
| outside | +1.754865 | +0.02000 | +0.01495 | No hit, continued past the part |
| delayed | +1.736865 | +0.00200 | −0.00305 | Hit part 11 at 16 |

The first two offsets were selected by examining the recorded geometry.
The delayed run was a follow-up prediction made before replay. All
three shifted segments entered posed box 11 at sample 15, including
the two that missed that step. Strict interior points were checked
along the segments. In the outside replay the pellet was inside the
detailed box from step fraction 0.97116 through the end of step 15
and until fraction 0.11614 in step 16. It remained active through 18.
The delayed hit registered at fraction zero of step 16, as expected
for a segment starting inside the box.

Pellet 1 independently hit target 4 at sample 16 in both the outside
and delayed trials. Target HP fell by 30 in the former and 60 in the
latter. This is why HP alone is insufficient. On the first affected
step the paired clock, pre-state, target pose, Y/Z coordinates and
velocity matched the unshifted reference. The analysis also checks the
stored envelope against the PR 291 formula, position integration, impact
point and subsequent flight. This supports broad-phase exclusion in
these conditions. It does not isolate the exact Japanese branch by
instruction tracing or imply that all apparent misses have this cause.

## Private reproduction

Use PowerShell 7 and tools/Capture-HitTrial.ps1 in an isolated offline
debug session. Use a fresh trial name and output folder outside the
repository. Set -RamFirst 0. For h record 285 samples at -Interval 33000.
Continue j for 480 samples at 33367. For inside, outside and delayed,
restore the same start each time and record 20 samples at 33000 with
-OffsetX from the table. Default offset zero is read-only. Nonzero
offsets are only appropriate in a disposable matching test session.
Exit without saving. These parameters, allocation guards and coordinates
are specific to this checkpoint. Other saves will require relocation
and a new candidate search. No game data or private checkpoint ships.

Run the hit-boundary Python validator against that directory. It
requires the private timing logs, compressed windows and shift logs.
Results include input hashes. Verification is single-stage analysis
of captured data. Re-running it is distinct from a new emulator run.
