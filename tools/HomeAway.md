# JP target timing • TRACE 1.7.2

[2011 report](http://exarye.omaww.net/Entry/54/). Baseline 4945b99.
Offline Windows PPSSPP Gold 2.0.2 x64, JP UMD ULJM05698 1.01,
stock executable and no release plugin. No engine changes.

Pilot on the private r22zero six-unit operation test suggested a split
within teams. Confirm on all 30 ordered observer/actor pairs, exchanging
roles on the same numbered slots. Keep hardware and placement fixed.
The six native IDs partition into 1–3 and 4–6. This swaps the OKE
program roles, not the simulator's identity fields. Do not assume an
independent team swap is possible with the same fixed numeric ID.

Use identical Rusty Nails at 90 chips/s. One actor waits then jumps
in place. Each other OKE locks that actor by ID, reads back its number
and samples a target counter plus Assess Target Movement (jump).
Check both branch paths, lock IDs, sample timing, takeoff and the next
update. Vary actor delay, repeat, include no-jump controls and compare
altitude with action code. Classify by actor versus observer slot,
then by team. Confirm actual instruction order and data reads with
breakpoints, independently of the frame-end indicators.

Keep game data, private checkpoint and CPU captures local. Publish
only original measurement code, protocol and aggregate findings.
