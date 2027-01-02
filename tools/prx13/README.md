# JP v1.3 development · TRACE 1.7.2

Baseline b116f1d. [Cause and unmodified tests](../LeftRear.md).
Japanese UMD ULJM05698 1.01, Windows PPSSPP Gold 2.0.2 x64. Experimental,
offline, no distribution recommendation. Use the [v1.2 toolchain](../prx12/)
with the local phase.S and build.sh here. Do not mix plugins or old states.

Before the program loop, fill only null slot 10 on bodies 3 and 33 after
checking the exact slot 9 command digest. New objects use the game's
allocator. Its existing teardown iterates 256 script and 512 pose slots.
Eggnog inverts foot planting and selects four existing mirrored poses.
Nidhogg inverts lateral push and uses five reflected runtime poses
including the final blend. The stock command count, duration, braking,
loop and backward push are retained. No shipped motion asset or ROM edit.

Plan p4800–4820. Check normal cold load, inspect poses, compare all eight
directions and both movement commands on four bodies against v1.2, then
measure reflection of the trajectory, bones and boxes. Separate native
asymmetries of rest pose and mounts from motion changes. Report departures,
including transitions. No claims of multiplayer or replay compatibility.

Initial PRX SHA-256 9fe2f9d22afd165ed224c24b99a3855a7242d584389acd3e350c0d2ea7274f20
