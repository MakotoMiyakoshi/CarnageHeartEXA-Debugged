# Carnage Heart EXA JP v0.4

**日本語版 UMD ULJM05698 1.01 専用 · オフライン用**

Windows x64 の PPSSPP Gold 2.0.2 と PowerShell 7.2 以降が対象です。仰角・俯角、機体の外接箱、ターゲット自動旋回をまとめて修正します。ROMの編集は不要です。

1. ZIPを新しいフォルダーに展開し、4個の ps1 ファイルを一緒に置きます。旧版とは併用できません。
2. 個人用のセーブと分けたPPSSPPを使い、ネットワークから隔離します。WebSocketデバッガは外部からも接続可能な状態で起動することがあります。ポートを公開しないでください。
3. PPSSPPを完全終了した状態から、起動引数 `--debugger=43892` を付けて起動します。自分のゲームを通常起動し、戦闘前のメニューでデバッガからCPUを停止します。ステートは読み込まないでください。
4. ZIPの展開先でPowerShell 7を開き、下記を1行ずつ実行します。1行目は適合確認です。成功後に2行目で三修正を適用します。ポートを変えた場合は両方の番号を変更してください。

```powershell
./Invoke-ExaRotation.ps1 -Port 43892 -Bundle
./Invoke-ExaRotation.ps1 -Port 43892 -Bundle -Apply
```

5. 仰角とAABBの確認に続いて `Verified Both` が表示されたら、デバッガから再開します。エラー時は保存せずPPSSPPを完全終了してください。再起動すると修正は解除されます。

**注意**　`-Bundle` は必須です。省略すると自動旋回のみが対象になります。適用中はステートの保存・読込、通信対戦、公式戦や旧リプレイの検証を避けてください。格闘の先手、地雷によるダメージ、旋回後の射撃先や勝敗が変わる場合があります。適用中も通常のゲーム内セーブ処理は動作します。

## English quick start

For offline use with your own Japanese UMD, ULJM05698 revision 1.01. Tested on Windows x64 with PPSSPP Gold 2.0.2. Use PowerShell 7.2 or later. Extract all files together in a clean directory. Use an isolated memory stick and disconnect from untrusted networks. The debugger can listen on external interfaces. Never expose its port.

Start a fresh emulator with `--debugger=43892`, boot normally and pause the CPU through the debugger at a quiet menu before combat. Run the two commands above in the extracted directory. Adjust both ports if needed. The first command checks compatibility. The second writes and verifies the three changes in emulated RAM. Keep `-Bundle` for all three. Wait for the elevation, AABB and final `Verified Both` confirmations before resuming manually.

Fully exit without saving on any error. Clean restart removes the changes. Avoid stacked installations, save states, multiplayer, competitions and legacy replay comparisons. Corrected bounds can change melee and mine outcomes. Turning differently can change later choices made by the same program. No cross-version synchronization guarantee.

[Release notes and validation](https://github.com/MakotoMiyakoshi/CarnageHeartEXA-Research/blob/v0.4.0/tools/Validation04.md) · [Source](https://github.com/MakotoMiyakoshi/CarnageHeartEXA-Research/tree/v0.4.0)
