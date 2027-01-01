# v0.6 PRX investigation · TRACE 1.7.2

Scope is the elevation component of v0.4 only. Target ULJM05698 1.01.
In a clean PSPDEV v20261203 shell (psp-gcc 15.2), copy build.sh,
elevation.c and Brad Conte's public domain sha256.c and sha256.h from
https://github.com/B-Con/crypto-algorithms/tree/cfbde48414baacf51fc7c74f275190881f037d32
to a scratch directory. Run sh build.sh with LF inputs. Source hashes are checked.
The installer verifies two sites and three helpers, invalidates caches and checks
the resulting blocks against the v0.4 ElevationBlock.ps1 output.

## p3100 independent cold starts

Use the isolated v0.5 Windows lab (see ../prx/BootProbe.md), place elevation.prx
in the lab root. Run Test-Boot.ps1 -Lab LAB -Iso ISO -OutputDirectory NEW,
then python -B p3100_prx_boot.py NEW from the code root.
Gold 2.0.2 x64, debug, cheats and state autoload off. Five launches passed.
No marker in absent, mismatched manifest or plugins disabled controls.
APPLIED after 1829 and 1589 ms in enabled and repeat runs with fresh logs.
Zero TCP listeners at sampling. The marker asserts installation only.

## p3200 plan

In a separate lab replay private launch inputs with the running game's
update arithmetic under stock and release PRX. Require identical binary32
velocity, position and marker to prior corresponding captures for steep
positive and negative AP, ordinary AP and beams. Check ordinary drag over time.
Keep fixtures and the verification module out of the user package.

## p3200 result · 167 updates per arm

Windows x64 Gold 2.0.2, CPUCore=1. Cold starts with verifier only, verifier
plus release, and a fresh repeat with both. All three arms passed. The
additional 185 mm case extends the initial 147-step panel with a direct
positive-angle comparison to the integrated v0.4 capture.

| Shot | Steps | Axis ° | Stock ° | PRX ° |
|---|---:|---:|---:|---:|
| AP up | 57 | 76.05097 | 62.71580 | 76.06681 |
| Ordinary AP | 63 | 59.72239 | 59.74812 | 59.74812 |
| Beam up | 24 | 76.03499 | 76.03498 | 76.03498 |
| AP down | 2 | -69.82722 | -61.98687 | -69.89436 |
| Beam down | 1 | -70.25260 | -70.25261 | -70.25261 |
| 185 mm | 20 | 75.82429 | 62.69589 | 75.83832 |

Angles use the first displacement. Each step compared all three velocity
and position components and the marker as raw words. All matched the
respective archives. Ordinary AP and both beam controls retained stock
outputs. The AP floor exemption is decided at birth when the horizontal
minimum would distort flight. Later ordinary deceleration remains intact.

The test-only PRX checks the live blocks and runs the loaded 200-byte
update sequence in aligned PSP scratch space against private objects,
calling the game's math helpers. The return path is local to the test.
Horizontal velocity starts from axis times nominal speed. Position, X/Z
velocity and marker carry across steps. Vertical velocity at entry comes
from the stock capture each tick since gravity is outside this block.
Fixed delta is 1/30 s. Age distinguishes birth from later updates.
The verifier is compiled separately and never invokes the installer.

References are the v0.2 component retained in v0.4 (private r02 and r03),
plus direct v0.4 integrated comparisons for 185 mm (r28c, 20 steps)
and first downward AP and beam steps (r27). Both installation block
hashes match the v0.4 implementation at ba57ed3. Slot initialization
was verified by code identity only. This controlled replay does not
exercise a new full battle, allocator reuse, gravity, state restore,
multiplayer, physical PSP or other regional builds.

### Reproduction with private archives

1. In the same scratch build folder add verify.c, run.S and verify.sh.
   Run sh verify.sh and place verify.prx alongside elevation.prx in LAB.
2. Run python -B p3200_prx_replay.py ARCHIVES NEW prepare from code.
3. Run tools/prx06/Test-Replay.ps1 -Lab LAB -Iso ISO -Root NEW in pwsh.
   Use the same isolated settings as p3100, absolute paths without spaces.
4. Run python -B p3200_prx_replay.py ARCHIVES NEW check. Keep the sibling
   output folders private. Fresh output directories are required per trial.
   Archives are user-local and excluded from distribution.

Repeated analysis produced identical SHA-256 digests on this Windows host.

| Artifact | SHA-256 |
|---|---|
| Release PRX (two builds) | 1a89838ca51395ea33154870a44d4492417707d91b9201a0683ff5ec7cb71c79 |
| p3100 boots.json | c8a16fb5ffed8bfa36a397ca5e87aa4173c90fdc8404460a11bb2a401006ddd5 |
| p3200 replay.json | 51c139f9e78bddce25eca8706a381a92e06337f572edafceceb050b145cfacb3 |
| Active and repeat output | f0dd6a6e0cccd94d5ddb297d3a4215ede27ffd5a57932e3458700e90197c8e46 |

See [installation instructions](INSTALL.md).
