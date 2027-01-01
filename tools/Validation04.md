# JP 0.4 validation

Windows x64 PPSSPP Gold 2.0.2, ULJM05698 1.01, PowerShell 7.6.9, Python 3.9.1. TRACE 1.7.2. Tested the four scripts from RC1 commit 0e421fbd4f3154f010059b4bd066c52fbe72f44b, ZIP SHA-256 313575e98f12e27e4f6955c4c5140d69d47bd985f8ea76176fe8a18d2d841b87. All three changes enabled together. Private checkpoints and recordings remain local.

- Six Rusty Nails, F8 at 60 degrees, 300 s operation test. Same checkpoint time as stock and 0.3. All three patches verified before and after. Pool released at 301.055 s, 305 active samples, maximum gap 1.135 s, all 1,280 slots, 18 wraps, 50,597 continuous marker checks and 4,202 marked-to-unmarked reuse observations. Sampled stability only.
- Chayka downward rows 0–9 and Rusty Nail upward rows 10, 11 and 17. All 13 first velocities matched archived elevation-only results exactly. Ten improved over stock, three beam controls unchanged. Maximum angular residual 0.082 degrees. 1,168 complete outlines agreed with corner projections within 0.000013 game units.
- F8 at two angles, F10, F12, 185 mm and Molecule Explosive. Across 310 snapshots, 3,187 active records in the sampled projectile window matched the archived elevation-only fields including position, velocity, age, owner and marker. Counts include repeated observations.
- Six Agrios with AP and the narrow Select and Fire setup. At 420 ms after the first sampled conflict, the center shooter yaw changed from 15.626 to 0.281 degrees while lock 3 and attack 4 persisted. Patched lock bearing 1.083 degrees. All 66 outlines sampled at indices 10–20 matched within 0.000006.

## Exceptions and reproduction

Air plasma initially started 13,312 us early. Reacquired using the reference timestamps. For airfg and airbs one unit each at index 12 matched a partial 10-part union. Both were excluded from the complete count and retested 6 ms later with full agreement. This is consistent with mid-update sampling. Two 185 mm captures differed by 1 us with identical decoded records. A scheduled run matched every timestamp. No failed sample was counted as a pass.

Restore clean checkpoints per arm. Use Capture-Endurance with Test, BundleDir, Duration 310 and trial rc1. For trajectory and Agrios trials use Capture-HitTrial with Discover and RamFirst 0 after applying the bundle. Sample 15 times every 24,500 us for launches and 21 times every 60,000 us for Agrios (stock and full). For volley comparisons use Capture-WeaponWindow with Test, BundleDir and 24,500 us intervals, 40 samples each except burst with 110. SampleUs accepts reference times. Restart clean or restore the original research fixture between trials.

The tests cover specific formations and first shots. They cannot establish all chassis, sustained steering, original hardware, save state, network or replay compatibility. Changes to motion and collisions can change later target choices and winners.
