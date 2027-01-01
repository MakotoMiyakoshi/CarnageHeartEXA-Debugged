# v1.1 release validation · TRACE 1.7.2

Japanese UMD ULJM05698 1.01, PPSSPP Gold 2.0.2 Windows x64.
Base e64a20e, RC1 68a3bbd, extended capture 52fa8a8, analysis 3dde61d.
The release retains the RC1 binary. [Diagnosis, build and p4000–4200](prx11/README.md)
describe the initial 36 trials, cold boots and the flight, bounds and
turn regression panel. The limitations in that report refer to RC1 testing.

## p4300 · Stop firing and immediate reissue

At 90 chips/s, request eight rounds, wait, stop, test own firing and
request two rounds on the false branch in the same update. The true
branch parks separately. Require the expected branch, two pending rounds
without immediate ammo loss, then exactly two single-round decrements
and no reservations left. Sample every nominal 33,333 emulated µs.
These additional tests measure control flow and ammunition, not impacts.

| AP command | Consecutive wait settings | Passed | Prior rounds observed |
|---|---|---|---|
| Range | 5–50 | 46/46 | 0–8 |
| Gun sight | 5–50 | 46/46 | 0–8 |
| Direction | 5–56 | 52/52 | 0–8 |

Range and gun sight at wait 23 both reproduced the v1.0 failure
(parked on true with 97 of 100 rounds). Both RC1 repeats matched
the sweep excluding clock jitter. Nine additional fixtures (airga,
airn, airfg, airbs, particle, corpuscle, airplasma, airu, c215)
passed both commands mid-burst. Rusty Nail F8 also passed both.
Its initial observations through sample 73 ended with one outstanding
round. Extended captures through 103 reproduced the common prefix
and resolved both cases. The short windows are inconclusive alone.

Uninterrupted eight-round controls matched v1.0 across all sampled
non-clock fields in both modes. AP ammo dropped at samples
9/14/19/24/29/34/39/44 and F8 at 39/52/65/78/91/104/117/130.
The 178 records include 144 sweep runs, 20 additional weapon runs,
two short windows, two legacy stops, two repeats and eight normal
controls. Two exploratory captures are excluded.

## Four fixes together

One continuous six-OKE F8 battle from the allsixshot checkpoint ran
300.8378 emulated seconds to pool release. All 302 pool samples showed
activity, maximum gap 1.1011 s. Six owners, 272 peak live rounds,
1,280 slots seen, 18 cursor wraps, 50,071 same-projectile checks
and 4,191 marked-to-unmarked observations. All five code regions
verified at entry and exit. This tests coexistence under load.
It does not count stop events or establish full battle equivalence.

The extracted release plugin and manifest matched the test inputs.
All five no-debugger startup checks passed again (absent, wrong ID,
disabled, enabled, enabled repeat). Only the two positive controls
produced application markers. Debugger access is for measurement only.

## Repeat locally

Use isolated fresh profiles and private matching checkpoints. Follow
[p4000](prx11/README.md) first to obtain NEW/blocks. For each stage
boot the plugin with a fresh local debugger session. Run from the repo root.

```powershell
./tools/prx11/Capture-Extended.ps1 -Lab ARCHIVES -Run NEW -Port PORT -Stage range
# Repeat with sight, dir, controls, weapons, f8 and long
python -B p4300_extended.py NEW
```

Loading a checkpoint overwrites the plugin changes. The harness restores
four verified regions for v1.0 controls or five for v1.1. Private inputs
include the shot states with r27 metadata, r22zero with r25 metadata
and allsixshot. Keep states, RAM, ROM and raw recordings local.
Two analyses of the same inputs returned the same report SHA-256
`c39c4a76c7037de0a746de51ae8140fdffaaa97e54e12b6abb90cd1a6542fcd2`.
Pool input digest `b93b267a4b86dffb47e2026356c18f37bffe576b01b142fa07ae6713c89e8d2e`.
New captures can differ in clock and polling times.

Only AP received the consecutive timing sweep. Other fixtures used
a fixed wait. No claim covers every weapon, launcher, chip speed,
multiplayer, replay compatibility or real PSP hardware. Programs
depending on the stale state may change behavior. Use offline, start
fresh and keep old saves backed up.
