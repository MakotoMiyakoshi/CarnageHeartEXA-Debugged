# Auto Rotate target priority

[Wiki report and related techniques](https://w.atwiki.jp/chex/pages/296.html#id_0958b865). JP ULJM05698 1.01, PPSSPP Gold 2.0.2, no executable patch. Controlled RAM experiment only.

In the ordinary melee recording, slot 0 selected attack index 4 at samples 11–24. That fixture did not have a competing lock. In a separate moving Death Sphere fixture we injected Auto Rotate with zero direction and tolerance, varying only lock and attack indices. Capture-HitTrial with Discover, RamFirst 0, StepUs 400000. Use Rotation and Trial set to lock, override or direct. Restore the same checkpoint each time. CaptureSteps 15 with TickUs 10000 or 11 with TickUs 100000. Changes begin after four samples. The fixture check requires the private checkpoint.

With lock 4 and attack 3, bone zero's forward X at 80 ms was negative and identical to directly locking 3. Lock 4 alone gave positive X. The lock stayed 4. Attack cleared between 80 and 90 ms in the repeating directional launch program. The same direction difference appeared at 100 ms in the coarse run. A redundant manual reset after clearing was excluded. These are orientation observations. Natural Select and Fire, competing-lock melee and the reported recovery commands still require separate tests. No correction shipped.

## Other candidates from the techniques page

Investigate recoverable energy depletion ending battles before generation restarts, and early airborne crashes in high gravity. Test special-action first-round timing against reload state. Treat jump quantization, movement turn rates, cancellation, primary fire rotation, knockdown chains, option shutdown, mine altitude and lock tactics as gameplay behavior pending evidence of a defect. Do not change them based on the guide alone.

## Natural Select and Fire reproduction

Confirmed on ULJM05698 1.01 in Windows PPSSPP Gold 2.0.2, unpatched. The earlier limitation about natural Select and Fire is superseded. No rotation patch is included in v0.3.

Six Rusty Nails, 180 m field, 300 s operation test. Loop through nearest enemy ground lock, Auto Rotate straight ahead, Select and Fire W1 F8 (two shots, 200 m, center +98 degrees, width 180 degrees), then forward movement. The selection excludes the enemy directly ahead. Compare Auto Rotate at zero width (zero, repeat), disabled (off), and the initial wide setting (move, measured internal half angle pi). The latter used a 200 m range versus 185 m for the narrow setup. All six run the same program within each trial.

Use separate clean pre-battle states for different programs. Restore the zero state for repeat. Capture-HitTrial.ps1 with -Discover -RamFirst 0 -CaptureSteps 32 -StepUs 100000, 20 samples for repeat. No Rotation or OffsetX argument. Analyze the private directory with python -B p2200_rotation_natural.py PRIVATE_DIR. Windows Python 3.9.1. Input hashes cover the analyzed prefix. Compare the first five samples from slot 1 acquiring the conflicting indices. Use bone zero forward yaw and target bone centers projected onto XZ. This is a pose measure, with possible animation offsets.

| Arm | Yaw 400 ms after first observed conflict |
|---|---:|
| Auto Rotate, narrow | +14.133 deg |
| Same checkpoint replay | +14.133 deg |
| Auto Rotate off | 0.000 deg |
| Wide control | 0.000 deg |

Lock 3 persisted while attack 4 was selected. Final bearings in the narrow trial were -0.61 and +14.21 degrees respectively. The automatic turning flag was set at onset. HP remained 980. All five measured records repeated exactly. Controls were event-aligned, not identical RNG or absolute-time runs. This is a single formation and a deterministic replay. Post-attack persistence, recovery, mirrored cases, melee with a competing lock and the exact steering call site remain open. Do not globally replace the common attack target getter.
