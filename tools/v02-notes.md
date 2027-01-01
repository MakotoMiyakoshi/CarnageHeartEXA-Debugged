# EXA JP elevation patch 0.2 • validation

Tested with Japanese UMD ULJM05698 revision 1.01 under PPSSPP Gold
2.0.2 x64 on Windows. The patch writes only to the running session.
The original game, emulator, saves, checkpoints and raw captures stay
private. Neither PSP hardware nor the North American release was tested.

## Selection rule

Keep the original drag calculation and its speed comparison. When the
game would raise the speed to its floor on the very first update, skip
the floor for that projectile and remember that decision. For a round
that decelerates into the floor later, the original normalization and
scaling still run. The predicate observes the game's floor decision.
It does not apply an angle cutoff or measure angular error directly.

The marker uses the low bit pattern 1 in velocity W. The guarded
three-component arithmetic uses XYZ. A separate write in the spawn
path zeros W in the template before the successful allocation copies
it, including when the previous occupant was marked. The loader checks
the spawn loop, update block, and three helpers against known digests.
Both writes have readback checks. If anything fails, exit without
saving a state. The patch assumes the tested revision and an unmodified
session. Apply before battle. Loading another state may replace the code.

## Paired results

The same private checkpoint was reloaded for each arm. Sampling times
match exactly within every retained pair. We paired the opening volley
by owner, slot, age and launch axis. For the burst weapon we counted
four parents and their first two observed fragment groups. The 62
observations below include correlated pellets. The separate reuse
fixtures are excluded from the count.

| Command | Rounds | Corrected | Minimum shared updates |
| --- | ---: | ---: | ---: |
| Tungsten AP 60° | 1 | 0 | 63 |
| Tungsten AP 76° | 1 | 1 | 57 |
| Argon beam 76° | 1 | 0 | 24 |
| F8 60° | 8 | 5 | 21 |
| F8 76° | 8 | 8 | 21 |
| F10 76° | 10 | 10 | 21 |
| F12 76° | 12 | 12 | 21 |
| 185 mm 76° | 1 | 1 | 20 |
| Molecule Explosive 76°, including fragments | 20 | 13 | 18 |

All 50 selected first displacements moved closer to the launch axis,
with a maximum residual below 0.039°. The F8 pellet launched at 58.095°
moved at 57.390° originally and 58.131° with 0.2. All 12 unselected
rounds retained initial velocity. The normal AP record reached the
speed floor on update four. Position and XYZ velocity were bitwise
identical over all 63 sampled updates. The beam matched for 24.
Vertical velocity matched across the common tracked intervals.
All 16 fragments had different origins because their parent moved
differently. A matching fragment velocity does not imply a matching hit.

## Reuse stress tests

Only in the isolated reuse fixture did both arms reset the search
cursor to the first slot before each sample. Occupied slots were still
handled by the game. Twenty reuses matched owner, kind, origin, launch
axis and first-step selection against original flight. Nine unmarked
slots stayed unmarked, eight became marked, two marked slots stayed
marked, and one became unmarked. In that last transition slot five
was visibly inactive with W still marked, then received an unrelated
ordinary shot with W cleared. Its position and velocity matched the
control for 22 updates. An additional test planted the marker in empty
slot zero before normal AP fire. All 63 updates matched the original.
These tests do not establish safety under every allocator or weapon.

## Reproduction

Use the private Rusty Nail setup from [the earlier notes](History.md)
with matching ammunition and a pre-shot checkpoint. Run the capture
helper only on an isolated offline instance. Each trial uses a fresh
label, with suffix 0 for original and 1 for patched. The following is
the patched normal control after restoring its checkpoint.

~~~powershell
./tools/Capture-WeaponWindow.ps1 -Trial normal1 -Steps 100 -Interval 24500 -Test -OutputDirectory <private>
~~~

Use the labels and window lengths in the numerical validator's CASES.
Omit -Test in the original arm. For reuse use the F8 60° checkpoint
and -Recycle on both arms. For stale use the normal control checkpoint
and -SeedStale with -Test, comparing to normal0. Both fixtures depend on
the guarded empty pool layout. Exit the emulator after test captures.
Run the validator with Python 3.9+ and the private directory as its only
argument. It checks first displacement against velocity divided by 30
to 0.0001 game units. Input digests are included in the local report.
The released ZIP omits the research fixtures.

The first F12 pair had a 14521 microsecond start mismatch. Both original
files were moved intact to a private excluded subdirectory before a
fresh pair was captured. This deviated from TRACE O4's no-move rule.
The validator records both rejected digests and the discrepancy when
the archive is present. Subsequent acquisitions should always receive
new trial labels. The aggregate was regenerated in a fresh Python process
with identical output. This is single-stage verification, not a full
reconstruction. The patched ZIP also passed a fresh session check,
application, rejection of duplicate installation, a 76° AP firing test
and a post-restart original-code check.

Unverified areas include negative elevation, other ammunition, long
battles, simultaneous mods and hardware. Use offline only. Changed
trajectories may alter hits and desynchronize replays or multiplayer.
