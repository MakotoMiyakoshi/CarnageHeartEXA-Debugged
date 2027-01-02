# v1.2 release validation · TRACE 1.7.2 · p4620

RC1 tag v1.2.0-rc1 at 03e80e0. Same PRX as [p4600–4610](prx12/README.md).
Those instrumented comparisons establish the timing and control
observations. This stage checks normal startup, battle progression,
different rosters and weapons, and return to the menu in one process.

## Conditions and decision rule

Require a fresh APPLIED marker, no debugger, no state restore, completed
long battles with both sides surviving, multiple bodies and weapons,
working elimination and menu return. Block on a hang, crash, missing
installation or unexpected visible behavior. No seed or winner was
forced. A winner is not a numerical regression oracle.

2027-01-01, Windows x64 PPSSPP Gold 2.0.2, Japanese UMD ULJM05698
1.01. Vulkan, internal 1x, CPUCore 1, frame skipping and auto skip off,
cheats, WLAN, remote sharing, debugger on load and auto-load off.
A fresh hidden instance used a private memory stick copy and only
EXACombined. The new status file recorded APPLIED within two seconds
of starting. No TCP listener for the PID at the startup and final checks.
No WebSocket, memory operations, debugger, replay plugin or emulator
states in this stage. Background touch input was directed to this window
only. Capture used the emulator's Take screenshot command.

1. Start PPSSPP with --windowed, --memstick=PRIVATE, --nand=PRIVATE/PSP/NAND
   and the local ISO. Load the local Battle save B004 via System. Use
   Battle → Operation Test, 540 m, 20°C, reflective barrier, remaining
   durability and 300 seconds. Use the original saved programs.
2. Use the order below. Card IDs are private save slots. 01 Rusty Nail,
   02 Jailor, 03 Agrios, 04 and 05 different Dark Coffins,
   06 Grasshopper, 07 Negroni. Change view with R to sample other OKEs.
   Runs 1–3 and 6 used PPSSPP fast-forward for portions. Runs 4 and 5
   used normal playback throughout. Times are simulation seconds.
3. Inspect the HUD, logs and results. Check the menu counter and exit
   without saving. Capture indices are zero based. For the retained
   private run, python -B p4620_normal.py RUN checks file provenance,
   ordering and unique result images. Visual classifications are manual.
   The checker does not extract times or scores.

| Run | Enemy vs friend | Evidence | Outcome |
|---|---|---|---|
| 1 | 02 vs 06 | 17–24, 190.9 s observed | 300 s decision, Jailor won |
| 2 | 03 02 06 vs 07 05 01 | 30–40, 273.8 s | 300 s decision, enemy won |
| 3 | 04 ×3 vs 03 ×3 | 43–44 | Agrios side eliminated |
| 4 | repeat 3 | 45–46 | Agrios side eliminated |
| 5 | 02 ×3 vs 06 ×3 | 51–57, 117.4 s | Jailor side eliminated |
| 6 | 05 ×3 vs 07 ×3 | 59–67, 283.6 s | 300 s decision, Dark Coffin won |

All six returned results. Operation Test count rose from 45 to 51
(frames 11 and 68). No crash, hang or visible progression failure.
The three time decisions are inferred from the 300 s setting, victory
rule and survivors on both sides. No exact final tick measurement.
Barium AP and tungsten AP firing, lock and auto-turn indications,
hit and damage logs, Hornet and Napalm Rain loadouts and weapon
depletion were observed across the panel. Equipment display alone
does not prove individual projectile effects. This is compatibility
coverage with all five fixes installed, not a claim that every corrected
branch executed in every match. No online, hardware or old-state support.

## SHA-256

- PPSSPP e03edb69f2863dbe2327372169e09c04acc79aafb684bd41b027d7b3a71fbb05
- ISO f1c32a6ac0243e2043c4b0a5ec2e8d3234a90d24f2fc05bccb5da8caaf847289
- INI during run b2de051f2bd53cfdbc8ec4c6231984b327391641f81b605e41f21bcd30040094
- PRX fa3de763398f38a0ef97ecd84530379a58fc5f5546e768eea6b52014911b76a3
- capture.json 00c370a04eb48a6bacecd970101d1951aaa062afdf2f9f8f30d3deeb6c6e5fb2
- ZIP ebe419efcf4d905780e291d5ed834b7bf5371ae9fcbea6a97fe11b46df2c5018
