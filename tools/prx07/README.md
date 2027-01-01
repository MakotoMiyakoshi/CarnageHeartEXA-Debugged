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
