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
