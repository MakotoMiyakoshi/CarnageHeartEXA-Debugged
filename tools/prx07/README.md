# JP v0.7 combined PRX · TRACE 1.7.2

ULJM05698 1.01, PPSSPP Gold Windows x64 2.0.2. Base 426b16c.
Follow ../prx06/README.md with combined.c and combined.prx in place of
elevation.c and elevation.prx. Use tools/prx07 scripts and a fresh lab.
Run p3300_prx_boot.py against the new Test-Boot.ps1 output directory.
The PRX verifies all sites before writing and checks all three resulting
blocks against the JP reference at ba57ed3. If verification fails it
restores both components. The 88-byte outline patch matches the v0.4
payload SHA-256 ee8c6ee92356b2781314619b504719e62192a77561da935710e3b4c0ffbcd183.

## p3300 startup

Five cold launches passed. Plugins absent, mismatched manifest and disabled
produced no marker. Enabled and fresh-log restart produced APPLIED in
1829 and 1536 ms. No debugger, cheats, autoload or sampled TCP listener.

## p3400 protocol

Replay the 167-step p3200 panel and the outline site in each of three
cold starts (test module alone, plus release, repeat). Check every projectile
word and compare the six bounds to the v0.4 r27 airap and airbeam archives
and independent transformed corners within 0.0001. Test the three p1600
pellet paths at sample 15 against stock and fixed bounds. Require identical
repeat results. No partial-update filtering. Test module and captures stay
outside the distribution.

## p3400 results

All three launches passed on Windows x64 PPSSPP Gold 2.0.2, CPUCore=1.
No debugger or state arguments. Debuggers, cheats and state autoload were
off. No sampled TCP listeners. The same release binary ran alongside a
lab-only observer which does not invoke the installer.

For each cold launch the test module executed the live 88-byte outline
sequence in private scratch space with the game's transform and union
helpers. Inputs were scaled binary32 basis matrices with translated
centers prepared from captured poses. The first part initializes bounds,
later parts extend them. The independent check enumerated eight corners
per part. No samples dropped.

- All 180 poses (six units × 15 frames × two v0.4 r27 trials) matched all
  six archived faces bit for bit on both corrected runs.
- Across 183 poses including three controlled pellet cases, maximum
  absolute face error fell from 1.326291 to 0.00001173. Outside 0.0001
  tolerance, stock 183/183 and corrected 0/183. These are geometry
  differences. They do not measure the probability of a missed hit.
- All three stock boundary cases matched the original bounds exactly.
  An independent segment check intersected unit 4 part 11 each time.
  Positive gap means exclusion by the broad phase. Negative means overlap.

| Pellet 7, sample 15 | Stock gap | Combined gap | Entry fraction |
|---|---:|---:|---:|
| Inside | -0.020000 | -0.324629 | 0.970052 |
| Delayed | +0.001999 | -0.302629 | 0.970663 |
| Outside | +0.020000 | -0.284628 | 0.971163 |

The projectile replay in the same processes matched every velocity,
position and marker word across 167 steps per arm. Corrected output
matched p3200 exactly, including ordinary AP drag and both beam controls.
See [p3200](../prx06/README.md) for inputs and first-step angles.

These controlled replays test both correction sites. No fresh full match,
damage or motion dispatch, real hardware, multiplayer or state restore
was tested. Auto Rotate remains outside this preview.

### Reproduction

Build verify.sh as in p3200 with this directory's files. Place verify.prx
and combined.prx in LAB. From the code root use a fresh directory NEW
and absolute paths without spaces. ARCHIVES additionally needs hit15.

~~~powershell
python -B p3400_prx_replay.py ARCHIVES NEW prepare
./tools/prx07/Test-Replay.ps1 -Lab LAB -Iso ISO -Root NEW
python -B p3400_prx_replay.py ARCHIVES NEW check
~~~

Private archives are excluded. Two builds and repeated analysis agreed.

| Artifact | SHA-256 |
|---|---|
| combined.prx | d398a0ea22513aad275edc8245ef8de725bbd3786db8a0728f523af7845cd69f |
| p3300 boots.json | 62892aa859e58bfa0ff0ddf825ac397f78afe0f640353e377214f6b059979020 |
| p3400 replay.json | f5d86e9529512252d51cbed7f9422d6a33cdf8a3961213754a1b330f38fcf827 |
| Corrected bounds, both runs | ab14b4c5127a26e581d06559606fbd8c080520edd1030e4baeb0d4cb18094afb |

[Installation and removal](INSTALL.md)
