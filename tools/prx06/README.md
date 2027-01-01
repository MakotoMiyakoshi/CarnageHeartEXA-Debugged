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
