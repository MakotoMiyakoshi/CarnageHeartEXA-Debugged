# EXA JP v0.5 | PRX boot probe

**起動確認専用です。v0.4の三修正は含みません。** 日本語版 UMD ULJM05698 1.01 と Windows x64 PPSSPP Gold 2.0.2 で検証しました。

1. PPSSPPを終了し、ZIP内の PSP フォルダーをテスト用メモリースティックのルートに展開します。PSP フォルダーを二重にしないでください。既存の同名フォルダーは上書きしないでください。
2. プラグインを有効にし、ステートを使わずに日本語版EXAを通常起動します。デバッガ、チート、PowerShellは不要です。
3. 数秒後に `PSP/PLUGINS/EXABootProbe/start.log` を確認します。起動ごとに `EXA_BOOT_PROBE 0.5 module_start` が1行増えます。PPSSPPを完全終了して再度起動し、追記を確認してください。
4. 解除はPPSSPPを終了し、EXABootProbeフォルダーをPLUGINSの外へ移動します。

## Scope and installation

Cold-boot instrumentation only. The module appends one fixed line to its own log and returns. No game address reads, hooks, gameplay writes, external debugger or saved state. Its manifest selects ULJM05698. It does not independently check disc revision. Test only with your own Japanese UMD. No original game files are included.

Extract PSP into an isolated memory stick with plugin support enabled. The directory PSP/PLUGINS/EXABootProbe should contain plugin.ini and probe.prx. Start the game normally. Each cold boot should add one line to start.log in that directory. Fully exit and move the folder outside PLUGINS to uninstall. See [PPSSPP plugins](https://www.ppsspp.org/docs/reference/plugins/).

## Observations

Release fixture Windows x64 PPSSPP Gold 2.0.2, ULJM05698 1.01. Separate emulator copy, empty profiles seeded with matching settings, sound off. The repeat arm reused the enabled memory stick. Each arm used a fresh hidden process with only window mode, memory stick, NAND and ISO arguments. No debugger or state arguments, cheats off. The host observed the title and log externally. No TCP listener was observed for any test PID at the end-of-window check.

| Arm | New lines | First observed (ms) | Window (ms) |
|---|---:|---:|---:|
| No plugin | 0 | — | 8491 |
| Manifest set to ULJM00000 | 0 | — | 8336 |
| Plugin loading disabled | 0 | — | 8359 |
| Enabled, clean | 1 | 1823 | 8327 |
| Enabled, restart | 1 | 1306 | 8334 |

Times are host polling observations at roughly 250 ms intervals. They do not establish instruction timing or game code readiness. No battle, save-state, JIT invalidation, console or cross-platform claim. Before porting v0.4, verify the target code is mapped, original digests match and instruction-cache synchronization works.

## Reproduction

Source commit e62af18. [PSPDEV v20261203](https://github.com/pspdev/pspdev/releases/tag/v20261203), Ubuntu x86_64 archive SHA-256 `31a0ce300f9d8551fb0687a6272459216015dbdfabc2ecbfddb1ac4ce1e7d6b0`. Ubuntu 24.04 WSL2, psp-gcc 15.2.0, libmpc3 1.3.1-1build1.1. Set PSPDEV and add its bin directory to PATH. Copy probe.c and build.sh with LF line endings to an empty build directory, then run `sh build.sh`. Two clean-directory builds produced identical 2,058-byte files. SHA-256 `e6e73df503e281208967d41fab79ae459e6ff50664bd1d3de3b123caa7a1314c`.

For private validation with PowerShell 7.6.9, prepare a separate Lab folder containing the portable emulator and assets, probe.prx and a clean offline ms/PSP/SYSTEM/ppsspp.ini with plugin loading enabled, auto-load, network and cheats off. Use fresh paths without spaces. Test-Boot.ps1 creates test profiles, runs the local ISO and ends only its own test processes after observation. Keep profiles and raw JSON private.

```powershell
./tools/prx/Test-Boot.ps1 -Lab $lab -Iso $iso -OutputDirectory $captures
python -B p3000_prx_boot.py $captures
```

TRACE 1.7.2, Python 3.9.1. Confirm both hashes, the exact log contents and control outcomes. The validator pins this emulator and disc. Repeat the analysis against unchanged inputs for deterministic output. Fresh runs have different timestamps and process IDs.
