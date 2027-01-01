# EXA JP v0.8.0 PRX — Elevation, hit bounds and Auto Rotate

日本語UMD版 ULJM05698 1.01 用の試験版です。仰角・俯角、被弾判定枠、自動旋回を修正します。
v0.6、v0.7を外し、v0.4や他のパッチとの重複適用は避けてください。

1. PPSSPPを終了します。ZIP内の PSP フォルダーをテスト用メモリースティックのルートに展開します。
   既存の同名プラグインは上書きせず、別の場所に退避してください。
2. プラグインを有効にし、ステートを読み込まずに日本語版を通常起動します。
   デバッガ、チート、外部ツールは不要です。
3. PSP/PLUGINS/EXACombined/status.txt の更新日時と APPLIED を確認します。
   古いログは今回の適用を証明しません。確認前に古いログを移動すると確実です。
   他の表示やログ未生成の場合は終了し、版と構成を確認してください。
4. 解除するには終了後に EXACombined フォルダーを PLUGINS の外へ移し、通常起動します。
   適用前後のステート混用、対戦、リプレイの互換性は未検証です。弾道の違いで戦闘結果が変わります。

Tested on Windows x64 PPSSPP Gold 2.0.2, Japanese UMD 1.01 only.
This preview contains all three v0.4 fixes. Remove v0.6 and v0.7 first.
Conflicting Auto Rotate requests use the locked body’s default point.
Use an isolated memory stick. With PPSSPP closed, extract PSP at its root.
Enable plugins and cold-boot the game without loading a state. No debugger,
cheats or additional software required. Verify a fresh APPLIED in
PSP/PLUGINS/EXACombined/status.txt. If missing or different, quit and check
the build and other plugins. Avoid stacking patches. To uninstall, exit and
move EXACombined outside PLUGINS, then cold-boot. Avoid mixed states,
multiplayer and replay interchange. Trajectories can change match results.

Evidence and scope are in tools/prx08/README.md on research/prx-v08.
https://github.com/MakotoMiyakoshi/CarnageHeartEXA-Research/tree/research/prx-v08/tools/prx08
