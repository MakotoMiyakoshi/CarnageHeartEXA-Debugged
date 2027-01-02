# Left-rear movement · p4700 literature and test design

Scope is separate from the five fixes in v1.2. At planning time no JP experiment or fix
for these movement reports was claimed. See the JP results below.

- [Eggnog](https://w.atwiki.jp/chex/pages/23.html) reports difficulty
  moving back-left and describes a rapid left / rapid back-left
  cancellation sequence at three-frame intervals. The latter does not
  prove that a complete rapid diagonal step works.
- [Nidhogg](https://w.atwiki.jp/chex/pages/75.html) reports back-left
  failure without specifying the command type.
- [Community log, 2010-10-30, post 192](https://mattz.sakura.ne.jp/isweb/cgi-bin/che/index.cgi?d=1288404004)
  reports NO-ACT on Eggnog after trying left reverse. Source available
  via indexed excerpt during this search. The quoted player inquiry is
  not a manufacturer response. Neither the intended behavior nor the
  reason for the failure has been confirmed by the publisher here.

## Findings · Japanese UMD 1.01

The normal left-back entry is empty on disc for both bodies. The game
rejects the command before movement. Quick movement uses a separate
populated entry and reaches the requested quadrant. See p4710 through
p4730 below. No permanent change to the game or plugin was made.

## Initial hypotheses

[North American port at 67f87167](https://github.com/ComfyShorts/Carnage-Heart-EXA-Decomp/blob/67f87167ea19bb81797f62986831df7e1c0eb0a2/src/game/battle_sim.c)
models an unavailable script as refusal (return 3). Its diagonal order
is explicitly assumed. Direction 6 would select normal 10 and quick 27,
direction 7 normal 9 and quick 26. These are leads only. Verify Japanese
selector values independently before labeling directions or functions.

1. Determine whether the editor accepts each command and preserves its
   direction after reopening. Compare displayed command, execution and
   next chip. A persistent NO-ACT alone cannot identify the cause.
2. Start unmodified JP from rest, center of flat field, fixed heading,
   no auto-turn, no incoming fire, no collisions. Test Eggnog, Nidhogg
   and an independently verified diagonal-capable control. Cross all
   eight directions with normal and quick movement (48 cells per repeat).
   Repeat with heading rotated 180 degrees. Keep the opponent stationary.
3. For each cell record body ID, command, direction, dispatch result,
   selected script, available length, transition frame, facing and
   forward/lateral displacement in body coordinates. Use identical command
   durations and sample to completion. Compare left-back with mirrored
   right-back, straight back and pure left. Test the Eggnog cancel sequence
   separately from sustained movement.
4. Separate unavailable scripts, wrong selection, accepted zero motion
   and motion masked by interruption. Compare with v1.2 in a separate run.
   Do not synthesize missing assets or change general refusal logic.
   A design restriction remains possible even when refusal is confirmed.

## p4710 · Japanese disc inspection

TRACE 1.7.2, baseline 42a79e6. Read only the local Japanese UMD 1.01
image in memory. Use Python 3.9 with assertions enabled and the existing
pack reader from the North American project at 67f87167. Only the archive
decoder is reused. The counts come from the Japanese image.

~~~powershell
python -B p4710_catalog.py ISO UPSTREAM_CHECKOUT
~~~

Check 37 body definitions × six mirrored direction pairs across walk
and quick movement. Compare presence, not equal command counts. All
37 definitions contain 256 script sections. The only two asymmetric
pairs are Eggnog and Nidhogg normal slots 10 vs 9. Slot 10 contains
only the end marker in each. Slot 9 has 11 and 13 commands respectively.
Quick slots 27 and 26 are populated on both. Rusty Nail has both normal
slots (10 commands each). Bodies lacking both members of a pair are
not counted as asymmetric. This establishes the omission before loading.
The runtime test must still show which slot each command requests and
how an empty slot is handled. The reason for the omission is unknown.

- Reader SHA-256 b7a9d20d2425a3428225087b1dcb93cf701ab3b8bf91cded6979d18cd55a9230
- Report SHA-256 698b5bea20661a99a3f1db5846a3309072572f397f9f01cf05e4851f7802f7c0

## p4720 · PPSSPP direction panel

Windows PPSSPP Gold 2.0.2 x64, ULJM05698 1.01, no plugin. Same binary
and ISO as [p4620](Validation12.md). Read the JP body paths in the
loaded table at 0x08c19fcc. IDs 3, 33, 5 and 2 correspond to Eggnog,
Nidhogg, Rusty Nail and Jailor. Use a private pre-test confirmation
state, change the shared test card body ID in RAM before the game
loads motion data, then stop before the first program loop. Each
fixture uses six copies. This is a synthetic operation test, not
a legal six-Nidhogg team or a comparison of stock loadouts.

Restore per trial. Give one actor Move (amount 4) or Quick Movement
and then wait. Other units wait. Use zero-based slots 1 and 3 in
separate trials, opposite initial headings. This also changes side
and location. Read back the actor, initial basis, requested script
and return register immediately after the movement eligibility call.
Sample XZ displacement projected onto the initial left and forward
axes at dispatch and after five successive emulator time advances
(33333, 166665, 333330, 500000, 1000000 microseconds). Require the
requested script at the first follow-up, and the expected sign of
each requested horizontal component at the endpoint. For a refusal
require no active script, progression to the next chip and horizontal
displacement under 0.0001 throughout. Vertical settling is excluded.

The panel tests direct program execution. It bypasses editor selection
and persistence. It does not isolate all terrain and contact effects,
measure speeds, prove exact angles or test rapid cancellation combos.
Do not compare endpoint magnitudes as performance benchmarks.

### JP execution path

Move reads the table at 0x08bd2fc4 and Quick Movement at 0x08bd3118.
Both pass the script ID into 0x08843b8c. The initial availability
check at 0x088437b0 calls 0x088596e8 on the actor's motion controller.
It looks up the slot pointer and checks the command count of a present
object. A null entry causes the wrapper to return 3. The observed
return sites are 0x088444d4 and 0x088449c4. The program proceeds to
the wait chip. This return is sampled before any displacement and is
distinct from the later program-state field. The Japanese addresses
were derived locally. No North American addresses were applied.

### Reproduction

Use isolated debugger sessions, no release plugins and no personal
play session. Provide the private r22zeroask fixture. The first root
holds three bodies and the second holds Jailor. The harness consolidates
the incremental capture commands. Input rows and savestates stay private.

~~~powershell
foreach ($stage in 'Setup','Panel') {
    ./tools/Capture-LeftRear.ps1 -Lab LAB -Run PRIMARY -Port PORT1 -Stage $stage
    ./tools/Capture-LeftRear.ps1 -Lab LAB -Run SECONDARY -Port PORT2 -Stage $stage -Jailor
}
python -B p4720_movement.py PRIMARY SECONDARY
./tools/Capture-LeftRear.ps1 -Lab LAB -Run PRIMARY -Port PORT1 -Stage Probe
python -B p4720_movement.py PRIMARY SECONDARY --probe
~~~

### Results

Accepted trials out of two initial headings in each cell.
The script columns list normal / quick IDs. Each body column gives
normal / quick acceptances. All accepted trials passed the direction
sign check. Both empty entries refused in both orientations.

| Direction | Scripts | Eggnog | Nidhogg | Rusty Nail | Jailor |
|---|---|---|---|---|---|
| Left | 4 / 31 | 2 / 2 | 2 / 2 | 2 / 2 | 2 / 2 |
| Right | 3 / 30 | 2 / 2 | 2 / 2 | 2 / 2 | 2 / 2 |
| Forward | 1 / 28 | 2 / 2 | 2 / 2 | 2 / 2 | 2 / 2 |
| Back | 2 / 29 | 2 / 2 | 2 / 2 | 2 / 2 | 2 / 2 |
| Left forward | 8 / 25 | 2 / 2 | 2 / 2 | 2 / 2 | 2 / 2 |
| Right forward | 7 / 24 | 2 / 2 | 2 / 2 | 2 / 2 | 2 / 2 |
| Left back | 10 / 27 | 0 / 2 | 0 / 2 | 2 / 2 | 2 / 2 |
| Right back | 9 / 26 | 2 / 2 | 2 / 2 | 2 / 2 | 2 / 2 |

124 accepted, four refused among 128 trials. The refusals all used
direction 6, slot 10, null pointer and result 3. The other 124 returned
0. One example per body at index 1, final displacement in simulation
units, positive left and positive forward, rounded to two decimals.

| Body | Normal left back | Quick left back |
|---|---|---|
| Eggnog | (0, 0) | (6.31, -7.24) |
| Nidhogg | (0, 0) | (38.05, -38.05) |
| Rusty Nail | (0.98, -2.90) | (5.49, -6.15) |
| Jailor | (0.34, -1.43) | (3.31, -4.93) |

## p4730 · Causal control

Six additional restores. Change only the actor's slot 10 pointer in
temporary RAM relative to the corresponding baseline. On Eggnog and
Nidhogg, point it at that same unit's straight-back script. All four
requests now returned 0, started slot 10 and reproduced every sampled
horizontal displacement of their own straight-back control. On Rusty
Nail make that pointer null. Both requests now returned 3, with no
horizontal movement. This bidirectional intervention identifies the
empty entry as the proximal cause. Substituting straight back is not
a directional fix. There is no evidence here of developer intent.

The tests never wrote game executable code or modified the ISO.
Only the measurements and code are described publicly. Save states,
raw traces and game resources remain local. Two early setup attempts
did not reach the confirmation breakpoint and were excluded. Pilot
commands were repeated in the complete panel.

- p4720 report SHA-256 f2ef81c595bcfcade0bee1e0cdf08e2bdb3220946b2f6ef479c03af66176d5cf
- p4730 report SHA-256 8d97b81d5ffed76fec150a5fe0fffb79f7a547a950bebadcf9ddaa8914f52991
