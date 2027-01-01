# JP 1.0 · integrated validation

TRACE 1.7.2, Windows x64, PPSSPP Gold 2.0.2, ULJM05698 1.01.
Source 7352f7c and [p3700 analysis](../p3700_live.py) at 01d26ef.
The release promotes the tested 0.8 PRX unchanged. Its internal module
version remains 0.8. SHA-256 4d4604573be864b22d00df93f01cb765bef421b4a981d606460f32cd32ac324f.

## What ran

- [Cold boot and selection controls](prx08/README.md). For release packaging
  we extracted the ZIP, checked the manifest and repeated all five p3500
  arms with the shipped PRX. No debugger, state or cheat loading.
- Live battles used the local PPSSPP debugger for repeatable checkpoints,
  timing, memory observation and breakpoints. A stock state reload restored
  original instructions even though status.txt still showed APPLIED.
  We copied the four verified runtime blocks from a fresh plugin launch
  into the paused clean fixtures, checked their pre/post digests, and checked
  again after each run. No alternative steering or mock point helper.
  The boot and battle tests are separate. They do not establish an uninterrupted
  boot-to-battle run without test instrumentation.
- Six Rusty Nails, F8, 300-second operation test. Pool released at
  300.337288 s. All 304 samples active, last at 299.299 s, maximum gap
  1.134466 s. Six owners, 1,280 slots, 18 wraps, peak 273 rounds.
  50,352 continuous marker checks and 4,182 marked-to-unmarked reuse observations.
- 21 decoded time series matched their reference windows. Checks compare
  clocks, HP, motion, bounds, poses, projectile fields, all six target
  pairs and the monitored Auto Rotate fields. These are sampled fields,
  not complete RAM comparisons.

## Real target lookup

The test stopped at the steering call and followed the actual game lookup
to the target object, its default point, the return buffer and the argument
passed to heading calculation. All three XYZ components matched in each
case. The shared aim cache retained the attack target's point, distinct from
the lock point. The two target indices survived the call unchanged.

| Fixture | Unit | Lock | Attack |
|---|---:|---:|---:|
| F8 zero width | 1 | 3 | 4 |
| F8 finite width | 1 | 3 | 4 |
| Melee conflict | 5 | 2 | 0 |
| Agrios AP | 0 | 3 | 4 |

Both F8 fixtures produced the expected eight-round opening volley and
tracked the lock within 2 degrees at the comparison frame. Agrios retained
both targets and produced four AP records. The conflict melee run matched
all 228 unit target pairs against the two-fix control and turned toward
the lock. Ordinary melee and mine runs included damage and matched the
previous integrated elevation and bounds fixtures over 27 and 26 samples.
These tests do not guarantee identical subsequent choices after movements
diverge. Specific subpart tracking remains unverified.

## Weapons and exceptions

Chayka rows 0–9 and Rusty Nail rows 10, 11 and 17 matched all 13 reference
first velocities. Ten corrections, three unchanged beam controls. Maximum
angular residual 0.081884 degrees. As in [v0.4](Validation04.md), the
initial plasma schedule began 13,312 microseconds early. Its first pose
snapshot differed. Excluded it and used all 15 reference-aligned samples.
The two previously identified partial bounds in airfg and airbs were
checked again at +6 ms. A first melee breakpoint attempt exceeded the
host wait budget. Repeated from the original checkpoint with a longer
wait. No timeout counted as success.

## Reproduce privately

Build in [prx08](prx08/) or use the release PRX. Use dedicated isolated
profiles, local-only debugger ports and an empty private run directory.
From a fresh PRX boot use [Capture-PrxLive.ps1](Capture-PrxLive.ps1)
with -Lab ARCHIVES -Run PRIVATE_RUN -Port PORT -Stage long. Then run
panel and points with separate isolated instances. Keep the generated
blocks, states, RAM and all raw records private. The script consolidates
the session commands. Analysis requires the original private r03, r19,
r20, r25, r27, r27b and r29 archives and the matching local fixtures.

Run `python -B p3700_live.py ARCHIVES PRIVATE_RUN`. Repeated analysis of
the same inputs produced identical sibling p3700_live/validation.json
SHA-256 4c06715b4106a5c0991390500c9d19b0ca23e3eae6e246deaa5b39783fa19938.

Offline use only. No real PSP, network, cross-version replay, all-chassis
or save-state compatibility claim.
