# EXA JP 0.3 experimental

Both fixes together, offline only. ULJM05698 1.01, PPSSPP Gold 2.0.2 x64 on Windows, PowerShell 7.2+. Use an isolated memory stick and local-only debugger. Keep the three scripts together. Pause the emulated CPU in the debugger at a quiet menu before battle. Adjust the port to match your debugger.

```powershell
./Invoke-ExaCombined.ps1 -Port 43892
./Invoke-ExaCombined.ps1 -Port 43892 -Apply
```

First command checks compatibility. Second installs v0.2 projectile correction and v0.1 posed bounds together. Resume manually after verification. Never layer on another patch, save or load states during use, or use online. Fully exit without saving on any error. Rollback is best effort. Restart from clean boot to reset. Battles and replays can diverge.

## JP validation

Private checkpoints, fixed initial state per comparison, Windows Python 3.9.1, TRACE 1.7.2. Code b3b35db with expanded layout search for contact trials. Times below refer to emulator time. No hardware validation.

- Six Rusty Nails, F8 at 60 degrees, 300 s. Applied AABB then enabled elevation via Capture-Endurance -Test -Duration 310. Pool released after 300.55 s. All 1,280 slots observed, 18 wraps, 50,386 marker continuity checks. Sampled stability only. Stock and elevation-only references came from earlier runs.
- Combined installer, six units, Chayka firing down. Capture-HitTrial -Discover -RamFirst 0, 15 samples every 24,500 us per arm per weapon. AP changed from -61.987 to -69.894 degrees. Beam remained -70.253. Launch velocities matched v0.2. All 180 patched outlines agreed with transformed corners. The controlled outside pellet from the earlier boundary test also hit part 11 at sample 15. Duplicate installation rejected.
- Six Rusty Nails using long-range melee only. 27 samples at 100 ms. The first damage at index 14 switched from slots 0–2 to slots 3–5. This is material to competitive balance. The precise contact ordering remains unresolved.
- Six Rusty Nails issuing W3 Death Sphere then forward movement. 26 samples at 400 ms. First HP losses matched at index 9. HP differed from index 12. This tests the battle outcome, without attributing every HP loss to a mine or proving individual trigger accuracy.
- Both contact trials used stock, combined and AABB alone from the same state. Combined and AABB alone matched in sampled HP, motion IDs, poses and bounds throughout. Initial unchanged checkpoint bounds (one melee sample and two mine samples per unit) excluded. Remaining 156 melee and 144 mine envelopes matched within 0.000012. No claim of fairness or universal accuracy.

For reproducibility use trial names early and mine suffixed 0 stock, 1 combined, 2 AABB only. Capture with -Discover -RamFirst 0 -StepUs 100000 or 400000. Air trials use airap and airbeam suffixed 0 or 1. Use the original outside offset 1.754865 for the 20-sample boundary replay. Private captures, saves and game files are excluded.
