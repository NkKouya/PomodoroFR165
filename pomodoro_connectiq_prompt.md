# Garmin Forerunner 165 向け ポモドーロタイマー開発 指示書

あなたは Garmin Connect IQ アプリ開発のエキスパートです。
以下の要件に従い、**Forerunner 165 で動作するポモドーロタイマーの Watch App** をゼロから作成してください。

---

## 0. 前提・進め方

- 私（依頼者）は Garmin アプリ開発は初めて。**各ステップで何をしているか日本語で説明**しながら進めること。
- まとめて全部出力せず、**(A) 環境構築 → (B) プロジェクト雛形 → (C) 実装 → (D) ビルド/実機転送** の順に段階的に進める。
- 各段階の区切りで「ここまで動作確認してください」と私に確認を促すこと。
- コードは **Monkey C**、SDK は **Connect IQ SDK**、エディタは **VS Code + Monkey C 拡張**を使用。
- OS は私の環境（Windows / PowerShell）を想定。コマンドは PowerShell 用で示すこと。

---

## A. 開発環境セットアップ（ゼロから）

以下を順番に、コマンドとスクショで確認すべきポイント付きで案内すること。

1. **Connect IQ SDK Manager** のインストール（Garmin Developer サイトから取得）
2. SDK Manager から **最新の Connect IQ SDK** をダウンロード＆有効化
3. **Forerunner 165 のデバイスを SDK Manager の Devices に追加**（シミュレータで使うため必須）
4. **VS Code** に **Monkey C 拡張機能**（Garmin公式）をインストール
5. **開発者キー（Developer Key）の生成**（`openssl` または Monkey C 拡張のコマンドパレット `Monkey C: Generate a Developer Key`）と、その役割の説明
6. VS Code コマンドパレットで **`Monkey C: Verify Installation`** を実行し、環境が正しいか確認

各ステップで「正常なら何が表示されるか」を明記すること。

---

## B. プロジェクト雛形の作成

1. VS Code コマンドパレット `Monkey C: New Project` でプロジェクトを生成
   - プロジェクト名: `PomodoroFR165`
   - タイプ: **Watch App**
2. 生成された **ディレクトリ構成（`manifest.xml` / `source/` / `resources/` など）の各役割を説明**
3. **`manifest.xml` を Forerunner 165 専用に設定**
   - 対象デバイスを **`fr165`（および対応するなら `fr165m`）のみ**に絞る
   - 最小 API レベルを Forerunner 165 が満たすバージョンに設定
   - 必要な permission（`Attention` 等）を明記
4. シミュレータで「Hello World 相当」が起動することをまず確認させること

---

## C. 実装要件（フル機能）

### C-1. タイマーのコア仕様
- **作業 25分 → 短休憩 5分** を1セットとし、**4セット完了後に長休憩 15分**
- フェーズ遷移: `Work → ShortBreak → Work → ShortBreak → Work → ShortBreak → Work → LongBreak → （セット数リセットして繰り返し）`
- 残り時間は **`mm:ss` 形式**で大きく中央表示
- 現在のフェーズ名（作業 / 休憩 / 長休憩）と **現在のセット数（例: 2/4）** を表示

### C-2. 状態管理
- 状態を enum 的に管理: `WORK`, `SHORT_BREAK`, `LONG_BREAK`, `IDLE`, `PAUSED`
- 完了セット数のカウンタを保持
- `Toybox.Timer.Timer` で1秒ごとにカウントダウン
- 再描画は **`WatchUi.requestUpdate()` を稼働中のみ**呼び、省電力を意識すること

### C-3. 操作（Forerunner 165 のボタン構成に準拠）
- **START/STOP ボタン**: 開始 / 一時停止 / 再開
- **BACK ボタン**: リセット（押し続けで全リセット、など妥当な割り当て）
- **UP/DOWN ボタン**: 現在フェーズのスキップ、または設定画面への遷移
- `WatchUi.BehaviorDelegate` / `InputDelegate` でボタンを処理し、割り当てを一覧で説明すること

### C-4. 通知（フェーズ切替時）
- フェーズが切り替わるタイミングで **`Toybox.Attention.vibrate()` によるバイブ通知**
- ⚠️ **Forerunner 165 はスピーカー非搭載**。`playTone()` は鳴らない前提とし、**バイブ中心**で設計すること。トーン系を入れる場合も `Attention has :playTone` で対応チェックしてから呼ぶこと
- バイブは **作業開始 / 休憩開始 / 長休憩 / 全完了** でパターンを変える（振動回数や長さで区別）

### C-5. 設定変更（ユーザーがカスタマイズ可能に）
- **作業時間 / 短休憩 / 長休憩 / セット数** を変更できるようにする
- 実装方式は次の2案を提示し、Forerunner 165 で確実に動く方を推奨理由付きで選ぶこと:
  - (a) **`Properties` + `settings.xml`**（Connect IQ Store / Garmin Connect アプリ経由の設定）
  - (b) **オンデバイス設定画面**（UP/DOWN で値を増減する自作メニュー）
- 変更値は **`Application.Storage` または `Properties`** に永続化し、再起動後も保持されること

### C-6. 画面描画
- `WatchUi.View` の `onUpdate(dc)` で描画
- **Forerunner 165 は丸型 218×218px MIP ディスプレイ**。中央寄せ・はみ出し防止を意識したレイアウトにすること
- フェーズごとに**背景色や文字色を変える**（作業=集中色、休憩=リラックス色 など）と視認性が上がる
- フォントサイズは `Graphics.FONT_NUMBER_*` 系を活用し、残り時間を大きく見せること

---

## D. ビルド & 実機転送

1. シミュレータでの全フェーズ動作確認手順（時間を短縮したデバッグ用定数を一時的に使う方法も提案）
2. **`.prg` のビルド**（`Monkey C: Build for Device` または `Build Current Project`）
3. **Forerunner 165 を USB 接続し、`GARMIN/APPS` フォルダに `.prg` をコピー**して実機転送する手順
4. 実機での確認チェックリスト（バイブが鳴るか、設定が保持されるか、長時間動作で問題ないか）

---

## E. 成果物・コード規約

- ソースは機能ごとにファイル分割（例: `PomodoroApp.mc` / `PomodoroView.mc` / `PomodoroDelegate.mc` / `PomodoroState.mc`）
- **コメントは日本語**で、各メソッドの役割を明記
- マジックナンバー（25, 5, 15, 4 等）は定数化
- エラーが出やすい箇所（API レベル不一致、permission 漏れ、`has` チェック漏れ）を**事前に注意喚起**すること

---

## 最初にやること

まず **セクション A（環境構築）** から開始してください。
SDK Manager のダウンロード先と、最初の1コマンドだけを提示し、私が完了したら次に進む形で進行してください。
