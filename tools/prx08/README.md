# JP v0.8 combined PRX · TRACE 1.7.2

Japanese UMD ULJM05698 1.01. Base 8b31613, reference ba57ed3.
Follow ../prx07/README.md with tools/prx08 and p3500_prx_boot.py in a
fresh lab. The release PRX includes projectile, outline and Auto Rotate
corrections. The full rotation routine must match the accepted v0.4
Both variant after installation. The shared getter and aim helper must
retain their original hashes. Failed postchecks restore all three fixes.

## p3500 startup

Five hidden cold starts on PPSSPP Gold Windows x64 2.0.2. Require APPLIED
only for enabled and repeat. Controls are absent, incorrect manifest and
disabled plugins. Require no debugger, cheats, autoload or sampled listener.

## p3600 protocol

Repeat p3400 without changing its geometry or projectile acceptance tests.
In each arm, exercise cone selection and heading source on archived p2500
target pairs, plus forced controls. Require lock preference in the cone
with attack fallback. Substitute a temporary heading only for a valid
conflict during Auto Rotate with a successful point lookup and no explicit
fire turn. Require intact target fields, shared getter, aim cache, matrix
copy and source argument. A test-only token replaces the point lookup in
scratch space. This isolates selection from battle state and excludes yaw
integration or weapon dispatch from the claim.
