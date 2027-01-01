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

## Results

All five p3500 controls passed. The enabled and restart markers appeared
at 1851 and 1311 ms. The verified post-install rotation SHA-256 is
e640e52525ac722cdf78b459a3191952a0a4a9e7a40e6175fb79c995f7532e51.

Three fresh p3600 launches passed (observer alone, observer with release,
repeat). The observer runs loaded instruction sequences in scratch space.
Only the test copy substitutes a point token. The release calls the
original game helper. Inputs from r25 zero, finite and far supply the lock,
attack and Auto Rotate fields for six units over 78 samples. These 468
rows assume no explicit firing turn and a successful point lookup.
The 48 additional rows vary both flags and Auto Rotate for six target pairs,
including missing targets, identical targets and a melee conflict.

- All 516 cone, heading source and shared getter checks passed in each arm.
  The temporary point was selected in 96 archived-input cases and two
  additional cases per patched arm. Stock selected none. Target IDs and
  cache token stayed intact. Both patched runs preserved all 16 matrix
  words and the source argument.
- All 167 projectile steps matched the respective references, including
  ordinary drag and beams. All 183 corrected bounds met the corner
  tolerance. All 180 integrated v0.4 poses matched bit for bit.
  See [p3400](../prx07/README.md) for the identical boundary panel.
- No new full match, actual shot or melee dispatch, point lookup, subpart
  tracking, multiplayer or hardware test. A conflict uses the locked body's
  default point. Different movement can change later targeting decisions.

### Reproduction

Follow p3400 with the scripts here, p3600_prx_replay.py and additional
private r25 captures. Keep all archives and lab outputs local.

~~~powershell
python -B p3600_prx_replay.py ARCHIVES NEW prepare
./tools/prx08/Test-Replay.ps1 -Lab LAB -Iso ISO -Root NEW
python -B p3600_prx_replay.py ARCHIVES NEW check
~~~

Rebuild and reanalysis SHA-256 digests matched.

| Artifact | SHA-256 |
|---|---|
| combined.prx | 4d4604573be864b22d00df93f01cb765bef421b4a981d606460f32cd32ac324f |
| p3500 boots.json | 1f7cf48836f3000c3da3aaffb8e9d1dac5918816b3f2893e1c6fdcd9583a6a13 |
| p3600 replay.json | e56cb9c6b933030d4d5bb0b64e5ec08197d1d68294b01c881c4a18b4d5fa9353 |
| Patched selection records, both runs | d7538c3fc3293f1383f6a6fe465b774d82bee58d28e35b2ffcfbf71939a46b51 |

[Install and remove](INSTALL.md)
