# EXA JP v1.0.0 PRX — Elevation, hit bounds and Auto Rotate

日本語UMD版 ULJM05698 1.01 用の正式版です。仰角・俯角、被弾判定枠、自動旋回を修正します。
v0.6〜v0.8を外し、v0.4や他のパッチとの重複適用は避けてください。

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
Includes all three v0.4 fixes. Remove previous versions first.
Conflicting Auto Rotate requests use the locked body’s default point.
Use an isolated memory stick. With PPSSPP closed, extract PSP at its root.
Enable plugins and cold-boot the game without loading a state. No debugger,
cheats or additional software required. Verify a fresh APPLIED in
PSP/PLUGINS/EXACombined/status.txt. If missing or different, quit and check
the build and other plugins. Avoid stacking patches. To uninstall, exit and
move EXACombined outside PLUGINS, then cold-boot. Avoid mixed states,
multiplayer and replay interchange. Trajectories can change match results.

Evidence and scope are in tools/Validation10.md on main.
https://github.com/MakotoMiyakoshi/CarnageHeartEXA-Research/tree/main/tools/prx08

旧ステートの読込で修正が消えても APPLIED が残ります。ゲーム内セーブを使い、
毎回通常起動してください。自動旋回の競合時はロック機体の標準位置を参照します。
PRXの内部バージョンは検証済みの0.8のままです。

Loading an old state can silently remove the fixes while leaving APPLIED
on disk. Use in-game saves and cold boot. The internal module version
remains 0.8 because v1.0 ships the exact tested binary. Offline only.
