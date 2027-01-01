# Depression tests on the Japanese UMD release

Windows PPSSPP Gold 2.0.2, ULJM05698 1.01, patch v0.2 (dd9e759).
The predicted sign symmetry held in the cases observed. We measured
the first displacement from a private pre-fire checkpoint in each arm.
The experiment reused the existing 76° setup with a negative command.
Rusty Nail's first launch reached only about −30°. Its exploratory
captures had different clocks and are excluded. The flying Chayka
reached about −70° with the same −76° command. We used this body and
W1 for the comparisons below. No elevation was imposed on live rounds.

| Trial | W1 row | Launch axis | Original | v0.2 |
| --- | ---: | ---: | ---: | ---: |
| airap | 0 | −69.827 | −61.987 | −69.894 |
| airu | 1 | −70.211 | −62.045 | −70.277 |
| airn | 2 | −70.030 | −62.018 | −70.097 |
| airbeam | 3 | −70.253 | −70.253 | −70.253 |
| airplasma | 4 | −69.982 | −69.982 | −69.982 |
| airga | 5 | −70.108 | −70.108 | −70.108 |
| airfg | 6 | −70.058 | −62.025 | −70.132 |
| airbs | 7 | −69.983 | −62.014 | −70.058 |
| airm4 | 8 | −69.827 | −61.994 | −69.909 |
| airm6 | 9 | −69.787 | −61.987 | −69.869 |

All angles are degrees. AP (0–2), special rounds (6–7) and napalm
(8–9) improved in all seven opening shots. All three beam controls
(3–5) retained their exact XYZ velocity. Vertical velocity matched in
all ten pairs. The small residuals include first-update dynamics.
These tests address launch direction only. The ground limits downward
flight. They do not establish range, impact damage or PSP hardware behavior.

For private replication use the operation-test setup in History.md,
100 rounds in W1 and one directional shot at azimuth 0°. Restore the
same pre-shot state twice. Use tools/Capture-WeaponWindow.ps1 with
-Interval 24500 and -Steps 36 (50 for airap). Use the labels above
with trailing 0 for original and 1 with -Test for patched. Pass the
private directory to the numerical validator. It requires identical
emulated birth time, shooter, slot, origin, axis and row, checks the
first displacement against velocity/30 within 0.0001 units, and
records private input hashes. Launch time and allocation depend on
the checkpoint. Only one first shot is scored per arm and row.
Single-stage reconstruction used Python 3.9 on the same inputs.

## Additional upward fire on Rusty Nail

The same numerical checks were also applied to three additional W1
rows at +76°, 38 samples per arm, using the same PPSSPP and patch.
The negative-angle records above were unchanged on reconstruction.

| Label and row | Launch | Original | v0.2 |
| --- | ---: | ---: | ---: |
| particle 10 | 75.857° | 62.689° | 75.877° |
| corpuscle 11 | 75.854° | 62.689° | 75.875° |
| c215 17 | 75.974° | 62.711° | 75.988° |

Rows 10 and 11 measure parent rounds only. These three tests do not
measure depression on these weapons or certify all weapon families.
All 13 comparisons require final elevation error below 0.1°.
