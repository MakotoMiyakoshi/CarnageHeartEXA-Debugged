# Auto Rotate correction candidate for JP 1.01

**Experimental. Offline only.** Use the current revision of Invoke-ExaRotation.ps1. Prototype 15cd069 is rejected. It failed to restore the matrix source argument before a shared transform call, changing turns even with no attack target. The corrected version restores that argument. The v0.3 download has no rotation patch.

Pause the debugger CPU at a quiet menu after a clean boot, before battle. Use a private isolated PPSSPP Gold 2.0.2 Windows x64 instance and PowerShell 7.2+. Keep the tools directory intact. Adjust the local debugger port as necessary.

```powershell
./tools/Invoke-ExaRotation.ps1 -Port 43892
./tools/Invoke-ExaRotation.ps1 -Port 43892 -Apply
```

For all three corrections, add -Bundle to both commands **instead of** installing individual patches. Never stack installations. The dry run checks the JP game ID, version, original code digests, generated digest and paused state. Application verifies readback. Resume manually. On errors, exit fully without saving. Rollback is best effort. Do not use saved states while patched, exchange replays or play online. Restart clean to remove. The PC guard cannot detect every suspended caller.

## Why two changes

Japanese addresses only. [Original reproduction](Rotation.md). The common getter at 0x0883D578 prefers attack index +0x9F78 when nonnegative, otherwise lock +0x9F74. The call at 0x08850450 checks target availability. That check remains. Two downstream decisions can redirect steering.

1. The call at 0x088504B8 selects the index for the cone test at 0x088504E0. Use the lock here when available, retaining the fallback on loss.
2. At 0x08850654–0x08850664 the heading calculation consumes the shared aim vector at unit +0xAF60. The upstream JP call at 0x0885028C populates it via 0x08841A48, whose 0x08841A70 call prefers the attack. Leave the shared vector and its producer alone. For a conflicting valid lock during Auto Rotate, request the locked body's default point into temporary stack space and supply it to the steering calculation. Skip the substitution for explicit body turns required by firing. Keep the original direction-fire branch.

The replacement fits inside the rotation routine by looping over the 16 matrix words. It uses a temporary vector, no per-unit marker and no file patching. The shared getter, fire selection and melee selection remain unchanged. A particular locked subpart is not separately reconstructed in the conflict path. Test subpart locks and chassis that turn their hull to fire before broader deployment.

## Measurements

Python 3.9.1, Windows, TRACE 1.7.2. Restore the same unmodified checkpoint per arm in the isolated research harness. Capture-HitTrial with Discover, RamFirst 0 and StepUs 100000. All indices zero based. Reuse the natural fixture with Auto Rotate width 0 or 8 degrees. For the latter set range 185 m. Compare slot 1 after 400 ms of lock 3 with attack 4. The heading is bone zero yaw in degrees, relative to world negative Z.

| Width | Stock | Cone only | Heading only | Both |
|---|---:|---:|---:|---:|
| 0 | 14.133 | 14.133 | 0.486 | 0.486 |
| 8 | 13.815 | 0.000 | 0.486 | 0.000 |

At zero width the patched lock bearing was 0.84 degrees. All eight first-volley pellets were observed. The mean launch bearing changed from 13.30 to 15.21 degrees. This is a steering correction, not a guarantee of identical ballistics. First acquisition matched for all six units. Slots 2 and 4 later selected differently at sample 16 after body poses diverged. Range and bearing filters operate on the new poses. No whole-battle equivalence is claimed.

Auto Rotate off (24 samples), wide control (20), ordinary melee (27) and repeat (20) matched their respective references for tracked fields. For the competing melee trial use farthest lock, narrow Auto Rotate, long-range melee and forward movement. All 228 unit observations across 38 samples matched both target indices. Slot 5 retained attack 0 when lock changed to 2. From samples 34 to 35 the unpatched yaw moved +1.21 degrees toward the attack, while patched yaw moved −11.61 degrees toward the lock. Compare direction against the bearing at sample 34 since both targets move.

The earlier prototype's results remain historical. For independent reanalysis use p2400_rotation_audit.py with four private directories in argument order (natural, ordinary melee, diagnostic, corrected). The cone-only intervention is unchanged. All numeric outputs and raw inputs remain local. Single formation and chassis, no hardware or endurance claim for this candidate.

## Combined verification (0.4 release candidate)

Run Invoke-ExaRotation.ps1 with -Bundle, then -Bundle -Apply from the extracted directory. Use ./ instead of ./tools/ for the command paths above. Do not run the older installer separately. Requires all four PS1 files in the same directory.

Compared archived v0.3 installer to the three-fix bundle on identical starts. Use p2500_bundle_rotation.py with a private directory containing zero, finite and far plus basezero, basefinite and basefar. Capture 20, 20 and 38 samples respectively. Same timing as above. Vanilla 0.3 yaw at 400 ms was 14.133 and 13.815 degrees. Adding rotation yielded 0.486 and 0.000 degrees. First target pairs matched across the formation. Subsequent selections diverged in slots 2 and 4 from index 16. Melee lock and attack indices matched across 228 observations. Only the tested conditions are covered. Use a clean offline session. No hardware, long-duration three-fix or multiplayer validation.
