# JP v1.3 development · TRACE 1.7.2

Baseline b116f1d. [Cause and unmodified tests](../LeftRear.md).
Japanese UMD ULJM05698 1.01, Windows PPSSPP Gold 2.0.2 x64. Experimental,
offline, no distribution recommendation. Use the [v1.2 toolchain](../prx12/)
with the local phase.S and build.sh here. Do not mix plugins or old states.

Before the program loop, fill only null slot 10 on bodies 3 and 33 after
checking the exact slot 9 command digest. New objects use the game's
allocator. Its existing teardown iterates 256 script and 512 pose slots.
Eggnog inverts foot planting and selects four existing mirrored poses.
Nidhogg inverts lateral push and uses five reflected runtime poses
including the final blend. The stock command count, duration, braking,
loop and backward push are retained. No shipped motion asset or ROM edit.

Plan p4800–4820. Check normal cold load, inspect poses, compare all eight
directions and both movement commands on four bodies against v1.2, then
measure reflection of the trajectory, bones and boxes. Separate native
asymmetries of rest pose and mounts from motion changes. Report departures,
including transitions. No claims of multiplayer or replay compatibility.

Initial PRX SHA-256 9fe2f9d22afd165ed224c24b99a3855a7242d584389acd3e350c0d2ea7274f20

## v1.3 RC1 · results

[Installation / 導入](INSTALL.md). PRX source 6d5c17c. Build a separate copy
with the SHA-256 sources and toolchain from v1.2. The new script pointers
are per-unit runtime allocations. Missing prerequisites or a nonempty
destination cause the unit to be skipped. APPLIED confirms installation
of the plugin hooks, not successful population of a particular unit.

### p4800 · startup and previous features

Five debugger-free launches including two APPLIED results and three
negative controls (absent, wrong ID, disabled). The separate verifier
replayed the projectile, posed AABB and auto-turn panel with the same
report digest as v1.2. In restored scenarios we also compared eight
stop/reissue traces (excluding elapsed microseconds) and 18 target-state
traces (actors in slots 2 and 5, nine cases each) to the prior captures.
All compared fields agreed. This is a subset of the v1.2 tests.

### p4810 · motion

Use the private p4720 body checkpoints from [LeftRear](../LeftRear.md).
Japanese UMD ULJM05698 1.01. One acting unit (zero-based slot 1),
other five waiting. Direct chip commands on synthetic hardware. The
unchanged game owns the scripts and poses after allocation. No game
resource files in the ZIP.

For each arm (v1.2, RC1), test 4 bodies × 8 directions × normal/quick.
All 32 quick and 30 unaffected normal cases agreed in the compared
fields. These include program state, sampled body transforms, pose
buffers, foot and acceleration fields, world matrices, box definitions
and outer bounds. The two previously unavailable normal commands now
returned 0 and moved left and back. Rusty Nail and Jailor remained
unchanged. This does not quantify execution cost or guarantee identical
results for every setup.

**Sampling correction.** Fixed microsecond reads differed in 15 Nidhogg
controls at one or more of samples 1, 2 or 7. One read caught a zeroed
position during an update. All other timestamps agreed. We repeated
those 15 pairs at dispatch and seven successive program-loop boundaries
(0x08820c1c). All eight records in each synchronized pair matched.
Timing outliers remain in the private report. No assertion of identical
emulator cycle counts.

### Reflection measurements

For Move amount 120, sample the next 55 program-loop boundaries after
dispatch. Compare slot 10 with slot 9 reflected across X=0, exchanging
Eggnog limbs 2–4 and 5–7, 8–10 and 11–13. Nidhogg world mounts 3–4
correspond to 5–6. Eggnog uses local poses 156–159. Reflected pose
translations, rotations and flags matched the four source poses in the
disc inspection. Nidhogg uses free pose slots 96–100. Its pose records
need X translation reflected and quaternion Y/Z signs reversed.

| Observation | Eggnog | Nidhogg |
|---|---:|---:|
| Final left, backward displacement (simulation units) | 18.4273, 24.1786 | 32.4080, 48.0693 |
| Peak reflected position error | 0 | 0 |
| Peak lateral foot displacement field magnitude | 0.5140 | 0 |
| Peak lateral acceleration field magnitude | 0 | 70.5 |
| Peak lateral velocity field magnitude | 0 | 22.8193 |

For the foot-driven biped and thrust-driven Nidhogg, fields at +0xb5c0,
+0xb6c0 and +0xb6e0 reflected within 0.0001 in every post-dispatch
sample. No engine-wide change to movement or collision code.

**Limits of reflection.** Eggnog's 14 body bones and outer AABB reflected
throughout. Nidhogg's resting tail bends to one side. Starting both
directions from that same pose gave early differences (maximum joint
position distance 6.6985 or less, outer envelope endpoint distance up to
2.8277). By sample 24 and through 55, joint positions, axis vectors,
outer bounds and paired core corners agreed within 0.0001. In an extra
diagnostic run only, reflect the four initial pose buffers of the left
actor before dispatch. All 55 comparisons then agreed, including all
29 Nidhogg bone transforms. RC1 never changes the starting pose.
A brief movement need not reach this steady interval.

**Hit geometry.** Across all three comparisons the stored envelope
covered every transformed box corner to within 0.00001 after dispatch.
The pre-update checkpoint itself predates the first envelope refresh and
is excluded. Eggnog attachments 14–16 are not a mirrored loadout.
Nidhogg has two offset boxes on bone 7 with a 0.05 mismatch. These boxes
are included in containment checks but excluded from symmetric segment
tests. For each paired core box and axis, test one central hit and a
parallel miss at 60% of the transverse full width. Compare each with
its reflected segment using the independent slab implementation.
4,620 Eggnog, 5,760 Nidhogg (samples 24–55) and 9,900 mirrored-start
Nidhogg comparisons agreed on hit/miss and normalized intersections
within 0.0001. This does not test actual fired projectiles or damage.
Identical hit outcomes on asymmetric parts are not promised.

### p4820 · cleanup spot check and constraints

In a six-Nidhogg diagnostic session we recorded 36 addresses (one motion
and five poses per unit). After exiting Operation Test through the game
menu, all 36 payloads showed the allocator's 0xDD fill. A conditional
breakpoint directly observed only nine distinct frees. This is not a
long-run leak test. The synthetic roster is not a legal team. Long
natural battles, multiplayer, replays and actual PSP remain unverified.

### Reproduce privately

Use PowerShell 7.2+, Python 3.9 and isolated PPSSPP Gold 2.0.2 Windows
x64. Prepare LAB and ROOT as in p4610 with the v1.2 blocks, ha and stop
directories plus move47/b3.ppst, b33.ppst, b5.ppst and move47b/b2.ppst
from p4720. Put the new combined.prx in ROOT/test13. BOOT is an
independent emulator copy with this PRX, the existing verifier and the
three private inputs in BOOT/replay. Never run on a personal session.

~~~powershell
./tools/prx13/Test-Boot.ps1 BOOT ISO BOOT/cases
./tools/prx11/Test-Replay.ps1 BOOT ISO BOOT/replay
python -B p4800_startup.py LAB BOOT
# On a fresh instrumented RC1 boot at title, before loading any state
./tools/prx13/Capture-Mirror.ps1 LAB ROOT PORT Save
# On disposable sessions with matching layout
foreach ($v in 12,13) {
    ./tools/prx13/Capture-Mirror.ps1 LAB ROOT PORT Panel $v
}
foreach ($stage in 'Long','Sync','Match','Targets','Stop') {
    ./tools/prx13/Capture-Mirror.ps1 LAB ROOT PORT $stage
}
python -B p4810_mirror.py ROOT/test13
~~~

Checkpoints replace the installed plugin. Only in the lab, reapply the
five verified blocks and relocate the live module down 0x20000 into
checked empty memory, adjusting six calls and internal references.
Two pilot attempts stopped the emulated CPU because the lab relocation
missed memcpy jump tables. Both were discarded. The corrected fixture
relocates these tables as well. The shipped PRX loads normally and does
not perform this relocation. The consolidated script repeated Match with
an identical capture hash. Raw traces and runtime memory stay private.

SHA-256

- Replay e56cb9c6b933030d4d5bb0b64e5ec08197d1d68294b01c881c4a18b4d5fa9353
- p4810 704d5a02166b89c05d64c395a55dc81e7197d1fc34c83f681c6af65c1488f60b
- ZIP 16ad24dba9a5290248127e0d16928293e761ae56f9a5d38c39c6ccf9e973b222
