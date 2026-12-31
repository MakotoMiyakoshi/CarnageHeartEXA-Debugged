# Carnage Heart EXA elevation investigation

This project investigates the reported steep-angle projectile discrepancy in
the Japanese UMD release (ULJM05698, game version 1.01) using Windows x64
PPSSPP Gold v2.0.2. The original game and PPSSPP are independent inputs.

Clone this repository into the TRACE project's `code/` directory. Supply your
own Japanese UMD ISO and the Windows x64 PPSSPP Gold v2.0.2 executable with its
adjacent `assets/` directory. The boot check validates both SHA-256 hashes and
generates its own JSON result. Use PowerShell 7 on Windows:

    & .\p0100_verify_boot.ps1 -Emulator <local-exe-path> -Iso <local-iso-path>

The Windows application debugger is transient and may listen on all
interfaces. Run the check on a trusted or isolated network. It closes its own
emulator process when done.

## Preliminary observations

The WebSocket boot check completed from a fresh emulator launch. The debugger
reported the expected game revision and an executing CPU. This verifies a
single TRACE stage; no reference-output comparison is claimed.

In an exploratory battle, a Rusty Nail used Directional Fire at azimuth 0
and elevation 76 degrees, with one shot requested from weapon slot 1.
Tungsten AP and Argon beam each consumed one round in separate runs. The
requested angle was confirmed in the chip editor. Muzzle angle and initial
projectile velocity were not measured. The observations do not establish the
reported defect or its threshold.

Relevant background:
[EXA community report](https://w.atwiki.jp/chex/pages/296.html),
[PPSSPP v2.0.2 debugger](https://github.com/hrydgard/ppsspp/blob/v2.0.2/docs/WebSocketDebugger.md),
and [TRACE v1.6.1](https://github.com/MakotoMiyakoshi/Topologically-Ranked-Analysis-Convention-for-Execution-TRACE/blob/main/TRACE_Rulebook.md).
