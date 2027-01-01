# v1.1 · Halt Action / Stop firing

TRACE 1.7.2. JP ULJM05698 1.01. Base e64a20e. Windows x64
PPSSPP Gold 2.0.2. Build as in ../prx08 using this folder.
Candidate PRX SHA-256 43b44232b7069cb64deb8356a2b1f1830b41b37305055ca734cc8c7bb5d9018e.

## p3800 and p3900 diagnosis

In unmodified JP directional fire the stop chip cancels the burst but can
leave weapon motion 42 active. The next action assessment still reports
firing. The duplicate script guard then prevents the two-round request
from reaching the queue store at 0x08842A08, although the outer call
returns zero. These are related effects. The same-clock control with no
stop retains the original burst. Two repeats per weapon and condition
(16 status trials, 28 reissue trials) and eight additional internal traces.
A one-tick delay recovered in the tested cases only. See the
[community report](https://yoshiexa.blog25.fc2.com/blog-entry-12.html).

## Change

Only the Stop firing path changes. A single NOP at 0x08844408 permits
the existing weapon cleanup call whenever the firing category is active.
The category guard, duplicate-script guard, cooldown and reservation
clearing loop remain. The installer verifies the original routine,
helpers and resulting digest and restores all four fixes on postcheck failure.
The three v1.0 payloads are unchanged.

## Regression criteria

Cold boot the plugin. For the private checkpoint panel, restore its four
original v1.0 blocks for controls and include the fifth verified block
for treatment. The observer uses the debugger. Old states overwrite PRX
effects. Never use these test scripts for normal play.

Two independent chip paths directly after intervention test firing status
and immediate two-shot reissue. Require a false result and exactly two
new rounds respectively. Compare uninterrupted eight-round bursts, duplicate
fire without stop, all-action halt and reticle off. Require equal shot
timing and ammo and cooldown traces for these controls. Require repeated
treatment results. Repeat the v1.0 geometry, flight and turn panel and
the five cold-start controls.

## p4000 live battle results

All 36 runs passed. Two independent checkpoint fixtures, Chayka AP
and Rusty Nail 215 mm, each with 4 intervention types, 2 observations
and 2 versions, plus 4 treatment repeats. Simulated chip execution set
to 90/s. Directional fire at 60 degrees, eight shots requested. Intervene
after the first shot and use the immediately following chip in the same
update to either assess firing or issue two more shots. No firing animation
or ammunition fields were set by the harness.

| Metric | v1.0 | v1.1 RC1 |
|---|---|---|
| Firing immediately after Stop firing | true | false |
| New rounds queued and emitted, both weapons | 0 | 2 |
| AP uninterrupted shot sample indices | 15,20,25,30,35,40,45,50 | identical |
| 215 mm uninterrupted shot sample indices | 8,25,42,59,76,93,110,127 | identical |

The additional rounds appeared at samples 28 and 33 (AP), 25 and 42
(215 mm). Immediate reissue means acceptance in the same update. The
weapon still has to prepare and cool down. The new rounds matched the
all-action halt control in timing. A duplicate fire command without a
stop did not restart or extend either burst. Control traces matched for
chip state, ammunition, pending and remaining counts, cooldown bits and
sampled births. Checked new owner-zero rounds in the first 64 slots,
guarded the pool cursor and independently checked ammunition loss.
Sample indices count nominal 33,333 microsecond steps, not host time.

## p4100 and p4200

All five cold-start controls passed with the release binary alone when
enabled. Fresh APPLIED markers appeared in 1602 and 1303 ms. The
debugger-free [p3600 panel](../prx08/README.md) was repeated with this
build and a separate test-only observer. The entire report matched the
v1.0 reference digest (167 projectile steps, 183 poses, 516 steering
cases per arm). No new endurance run. The live stop tests used a debugger
to restore the verified runtime blocks after loading private checkpoints.
No claims for other fire commands, weapons, arbitrary cancellation phases,
online battles, replays or hardware. Programs relying on the old delay
may act differently. Avoid loading emulator states.

## Reproduction

Use private archives outside the repository and fresh output paths.
For p4000 launch the ISO in an isolated PPSSPP instance with the release
plugin and localhost debugger. Run Capture-Halt.ps1 -Lab ARCHIVES
-Run NEW -Port PORT. Run python -B p4000_halt.py NEW/panel. The untouched
states are airapshot and c215shot with r27 range metadata. Keep NEW private.
For p4100 and p4200 use the corresponding p3500 and p3600 procedures with
the scripts in this directory and the new numbered analyzers. Use the
same PSPDEV toolchain and SHA sources described in ../prx06/README.md.
The p4000 validator was first invoked before capture completed and found
a missing file. Only the complete 36-run panel was counted.

Rebuilding produced the same PRX. Reanalysis of the final inputs matched.

| Artifact | SHA-256 |
|---|---|
| p4000 panel.json | 8dfdab1fdb13696070a933043c351a144291d487e3b36667222b1b90a577854b |
| p4100 boots.json | 43673cf5c65d290ffc6d505ab1e202bc370ba27e90d19273781ab748abf800bb |
| p4200 replay.json | e56cb9c6b933030d4d5bb0b64e5ec08197d1d68294b01c881c4a18b4d5fa9353 |
| RC1 ZIP | 80cd81098b8322f5b162904e5f275d4a22e65f42791c265a6f4dfba9a9b48588 |

[Installation and removal](INSTALL.md)
