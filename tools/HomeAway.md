# JP target timing • TRACE 1.7.2

[2011 report](http://exarye.omaww.net/Entry/54/). Baseline 4945b99.
Offline Windows PPSSPP Gold 2.0.2 x64, JP UMD ULJM05698 1.01,
stock executable and no release plugin. No engine changes.

Pilot on the private r22zero six-unit operation test suggested a split
within teams. Confirm on all 30 ordered observer/actor pairs, exchanging
roles on the same numbered slots. Keep hardware and placement fixed.
The six native IDs partition into 1–3 and 4–6. This swaps the OKE
program roles, not the simulator's identity fields. Do not assume an
independent team swap is possible with the same fixed numeric ID.

Use identical Rusty Nails at 90 chips/s. One actor waits then jumps
in place. Each other OKE locks that actor by ID, reads back its number
and samples a target counter plus Assess Target Movement (jump).
Check both branch paths, lock IDs, sample timing, takeoff and the next
update. Vary actor delay, repeat, include no-jump controls and compare
altitude with action code. Classify by actor versus observer slot,
then by team. Confirm actual instruction order and data reads with
breakpoints, independently of the frame-end indicators.

Keep game data, private checkpoint and CPU captures local. Publish
only original measurement code, protocol and aggregate findings.

## Result • p4500

Confirmed for the in-place jump in the Japanese game. In this fixture
the decisive variable is **which unit ran first**. There is no need to
postulate a special away-side branch. In particular the action-code
counter and the height counter do **not** have a common age.

Rows are observers, columns are jumpers, IDs are one-based. Each
entry is the first true jump assessment relative to the actor's
accepted jump, in simulation updates. Zero means the same update.
One means the following update. Self is excluded.

| Observer / actor | H1 | H2 | H3 | A4 | A5 | A6 |
|---|---:|---:|---:|---:|---:|---:|
| H1 | – | 1 | 1 | 1 | 1 | 1 |
| H2 | 0 | – | 1 | 1 | 1 | 1 |
| H3 | 0 | 0 | – | 1 | 1 | 1 |
| A4 | 0 | 0 | 0 | – | 1 | 1 |
| A5 | 0 | 0 | 0 | 0 | – | 1 |
| A6 | 0 | 0 | 0 | 0 | 0 | – |

All nine observations from home of an away actor were one update
late. All nine in the opposite direction saw the new motion immediately.
Within each team the three pairs in each direction split by ID too.
Team and slot pairs at +0x9F84/+0x9F88 were (0,0)…(0,2), (1,0)…(1,2).
We reassigned actor and observer programs to every slot without
changing these fields or moving bodies. The experiment cannot separate
team from absolute ID by assigning the same ID to both sides.

## Causal trace on stock JP

1. A counter lock and a separate ID read confirmed the intended target.
   At 0x0885501C the height input (source 13) reads the target's +0x74
   position component, scaled by 100 and truncated. The observer at
   0x08846D0C calls the live action classifier (0x0884CF00) on the
   same target. Its return at 0x08846D14 agreed with the chip branch.
2. The jump handler at 0x08844820 changes the actor's main motion
   (+0x1AE0) from 0 to 15 by 0x08844938. Earlier observers read 0.
   Later ones read 15. The position has not yet advanced. Action-code
   counter source 16 at 0x08855098 tracked this same split (0 vs
   1500 in hundredths), independently of the branch.
3. In each of six separate write-watch runs the first changing store
   to the actor's +0x74 was at 0x0884EEA8. At that store every OKE
   had already executed the relevant chip. All six instruction traces
   showed the old height throughout those chips and a higher value at
   the first read in the next update. This is sequential visibility of
   a motion change before position integration. It does not require a
   delayed copy of all target data.

For actor 4, observers 1–3 returned false and 5–6 returned true.
All read 0.00 m on that update, then 1.81 m on the next.
A program taking a backward difference on first detection therefore
gets a zero increment on 5–6 and +1.81 m on 1–3. These are sampled
increments, not a measurement of physical launch velocity. Actor 6
started at 0.08 m and reached 1.90 m. We compared each to its own
baseline. One step here is about 33.33 ms of emulated time.

## Controls and limits

| Arm | Result |
|---|---|
| Original wait 8 | 15 same, 15 next |
| Same checkpoint repeat | Same non-clock fields across seven samples |
| Wait 13 | Same non-clock fields relative to onset |
| Action code instead of height | 30/30 agreed with motion decision |
| No jump | No true decisions, no height changes |
| Judge before height | 30/30 same decision and old height |
| v1.1 four runtime fixes | Same sampled non-clock fields as stock |

For the reversed test the two branches wrote to different counters
preloaded with a sentinel one update before takeoff. No motion, physics,
team or target fields were injected. The main panel used six restored
runs per arm, five observers per run. The pairs share the same
checkpoint and are not independent random trials. The same pattern
survived changing the wait and chip order. This does not establish
an overall competitive advantage or test melee, every state category,
all CPU rates, other formations, hardware or other regions.

The control with v1.1 uses the five digest-checked runtime blocks from
the previously validated build after restoring a stock state. It is a
debugger-based regression comparison, not a fresh plugin startup test.
No release change. A potential fix must define a consistent read phase
without breaking same-unit checks or other programs that rely on timing.
Do not change global execution order based on this panel.

## Reproduction

Analysis code 5579071. Game and saves stay private. On a separate
memory stick, boot the JP game offline with a local debugger, no
plugin or cheats. CPUCore 1. Emulator executable SHA-256
`e03edb69f2863dbe2327372169e09c04acc79aafb684bd41b027d7b3a71fbb05`.
The [capture script](Capture-HomeAway.ps1) checks the private r22zero
state and r25 map hashes, clock and stock code. Its shared program
uses a three-chip loop at 90 chips/s. It seeds the requested target
number, sets the actor's start cell and leaves actual lock selection,
motion and movement to the game. Use only on a disposable test instance.
Use a new OUT folder and the matching private runtime blocks for v1.1.

```powershell
foreach ($stage in 'Panel','Order','Reverse','Patched') {
    ./tools/Capture-HomeAway.ps1 -Lab ARCHIVES -Run OUT -Port PORT -Stage $stage -BlockDirectory BLOCKS
}
python -B p4500_homeAway.py OUT
```

The [validator](../p4500_homeAway.py) checks identities, branches,
control trajectories, instruction order and height writes. The scripts
consolidate the capture commands used in separate stages. One early
trace failed on a PowerShell integer type mismatch and a setup snippet
omitted a closing brace before the patched run. Both were corrected
and rerun. Neither failed attempt was counted. Two analyses of the
completed inputs agreed. New clocks can change the private digest.

- Input manifest SHA-256 `4cbd4bce26bd009eb05000710a33a89547aa94c0e3c39291ce4225c15ff8006d`
- Report SHA-256 `8a7057ad812e98468067d14962c8418765fc4a7205c5b7f68bc6560c6c50014e`

## Follow-up • p4510–4530

Same offline stock JP checkpoint, emulator and 90 chips/s as p4500.
No changes to the release. All numbers below refer to observer decisions,
not separate battles. The actor was selected through the program start
cell and all observers locked it by ID.

### p4510 • action onset and reciprocal lock

Capture commit 06b444b. For each of seven actions, six actor slots
times five observers produced 15 same-update and 15 next-update detections.
The split followed order for **all 210** observer transitions. Action
code counters went from zero to nonzero with the same split.

| Program | Criterion |
|---|---|
| Move, turn, jump | Target categories 1, 2, 3 |
| Directional fire, melee, guard, special | Categories 4, 5, 6, 7 |
| Actor locks the opposite slot (1↔6, 2↔5, 3↔4) | Category 11 true same update in 3 cases and next in 3. Other 24 stayed false |
| Fire with jump query | 30 false despite a nonzero firing code |

Four sample epochs per run from one before onset through two after.
54 runs in total. The first actor-slot pilot was retained for that slot.
Results describe the start of actions, not the moment a projectile appears.

### p4520 • different update phases

Capture commit e94afb7. Outcomes for two slots, IDs 2 and 5. These
additional experiments use separate stimuli. Do not pool them with p4510.

- Shield. The checkpoint had no equipped options. For this synthetic
  test only, assigned option type 9 to the shared first hardware slot and
  one use to the actor in volatile memory. Issued the actual Activate
  Option chip. Verified timer activation. Of 10 observer decisions, 5
  detected activation immediately and 5 on the next update, by slot order.
  A naturally equipped team has not been tested.
- Heat. Seeded heat at 2185 before the burst. On each actor the F8 shot
  raised sampled heat from 2108 to 2213 (threshold 2200). All five observers
  first reported overheating together one update later. They also cleared
  together after cooling. Initial values 0 and 9999 supplied negative
  and positive controls on ID 5. No claim about other heat sources.
- Impact. Three opposing F8 shooters fired on the middle slot. Its two
  teammates, one before and one after it, agreed on reaction and action
  code for every locked sample. At sample 98 for ID 2 and 70 and 110
  for ID 5, motion 87 appeared. Both observers detected it on the next
  update in all three cases. This does not establish timing for melee
  damage or for every impact. A pilot's branch phase was misaligned and
  excluded. The aligned 55-step attempt showed no reaction, so the final
  window extended through sample 145. The validator originally expected
  continuous lock and stopped on losing the target. It now checks lock
  loss explicitly and excludes those samples from reaction comparisons.

### A separate observation on target loss

The two observers lost ID 2 at sample 133. Their action-code destinations
retained 96.00 while the movement query returned false. The ID 5 pair
lost its lock at 137. A controlled replay around the ID 2 transition
wrote distinct sentinel values to the two destination counters. Before
loss a valid read replaced both. At and after loss both sentinels survived
for action code, and at loss they also survived for height. Target ID
instead became zero. At 0x08854D2C the action-code failure path returned
0x0C in both observers with lock index -1. A stale counter therefore does
not prove the old target was read again. Guard dependent program branches
with a valid target check. No general counter-clearing fix is justified.
Other loss causes such as deliberate unlock or jamming remain untested.

### p4530 • feasibility only

A debugger probe recorded the actual return values on the last idle
update. On the onset update only, at the two target-only call returns
(0x088550A0 and 0x08846D14), it substituted the recorded value when
different. Read-only observations continued on the next update. This
is a controlled intervention at a known transition, not a general
snapshot implementation. It does not freeze an actor or delay a complete
observer program. Actors 3 and 4, five observers each, for jump, guard,
melee and fire. All 40 detected onset together on the next update with
matching action codes. Unmodified intermediate results matched p4510.
Actor main motion and last chip matched the baseline in this short
window. Ammunition was still full. No inference about subsequent shots,
self-query chips, combat balance or PRX performance follows.

For any candidate implementation, sample relevant target state before
the first OKE program. Retain current lock validity, self decisions,
and failed-read behavior. A blanket one-update delay would also delay
observations that are already consistent. Test link changes, cancellation,
self checks, stale identifiers and independent fixtures before adoption.

### Repeat and audit

Use the same private inputs and isolated instance described above,
a new output folder, and no plugin. The final capture script consolidates
the separate trial commands. Never use on a personal play session.

```powershell
foreach ($stage in 'Actions','States','Loss','Probe') {
    ./tools/Capture-HomeAway.ps1 -Lab ARCHIVES -Run OUT -Port PORT -Stage $stage
}
python -B p4510_actions.py OUT
python -B p4520_states.py OUT
python -B p4530_phase.py OUT
```

Report SHA-256 values in order

- `3cec1d5403b07469aa752f5ab8e31e09ea2561b440f5ccb3f6f367f14a623057`
- `59406cda879213103ec81beaf7d09ffd23ad011cb34321bb74dcd458b7d7cea3`
- `4a717bee9a524ee9ee0f9481fed5f7401add2eb4fd65b5d1d3174e3614974836`
