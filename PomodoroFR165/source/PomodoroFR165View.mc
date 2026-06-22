import Toybox.Graphics;
import Toybox.WatchUi;
import Toybox.Timer;
import Toybox.Lang;
import Toybox.Attention;

// =============================================================
// メイン画面の描画 + 1秒タイマー + フェーズ切替時のバイブ通知。
// 状態は PomodoroState に委譲し、本クラスは表示と制御に専念する。
// =============================================================
class PomodoroFR165View extends WatchUi.View {

    private var _state as PomodoroState;
    private var _timer as Timer.Timer;

    function initialize() {
        View.initialize();
        _state = new PomodoroState();
        _timer = new Timer.Timer();
    }

    // Delegate から状態を参照するためのアクセサ
    function getState() as PomodoroState {
        return _state;
    }

    // レイアウトXMLは使わず onUpdate で直接描画する
    function onLayout(dc as Dc) as Void {
    }

    // 画面復帰時（設定画面から戻った時など）に設定変更を反映する
    function onShow() as Void {
        _state.loadSettings();
        if (_state.isIdle()) {
            // 未開始なら新しい作業時間を残り時間に反映
            _state.remainingSec = _state.phaseDurationSec(PomodoroConfig.PHASE_WORK);
        }
        WatchUi.requestUpdate();
    }

    function onHide() as Void {
    }

    // ---------------- タイマー制御 ----------------

    // 1秒ごとに呼ばれるコールバック
    function onTick() as Void {
        var ended = _state.tick();
        if (ended) {
            var before = _state.phase;          // 遷移前フェーズ
            var after  = _state.advancePhase();  // 遷移後フェーズ
            vibrateFor(before, after);
        }
        // 稼働中のみ再描画（省電力）
        WatchUi.requestUpdate();
    }

    // タイマー開始（1秒周期・繰り返し）
    function startTimer() as Void {
        _timer.stop();
        _timer.start(method(:onTick), 1000, true);
    }

    function stopTimer() as Void {
        _timer.stop();
    }

    // ---------------- ボタン操作に対応する処理 ----------------

    // START/STOP：開始 / 一時停止 / 再開
    function togglePlay() as Void {
        if (_state.isRunning()) {
            _state.pause();
            stopTimer();
        } else {
            var wasIdle = _state.isIdle();
            _state.start();
            startTimer();
            if (wasIdle) {
                vibrateWorkStart(); // 最初の作業開始を振動で知らせる
            }
        }
        WatchUi.requestUpdate();
    }

    // フェーズスキップ（UP/DOWN 短押し）
    function doSkip() as Void {
        if (_state.isIdle()) {
            return;
        }
        var before = _state.isPaused() ? _state.prevPhase : _state.phase;
        var after  = _state.skip();
        vibrateFor(before, after);
        if (_state.isRunning()) {
            startTimer(); // スキップで稼働状態になったらタイマー再開
        }
        WatchUi.requestUpdate();
    }

    // 全リセット（BACK）
    function doReset() as Void {
        stopTimer();
        _state.reset();
        WatchUi.requestUpdate();
    }

    // 設定画面を開く（UP/MENU 長押し）
    function openSettings() as Void {
        WatchUi.pushView(buildSettingsMenu(), new SettingsMenuDelegate(), WatchUi.SLIDE_UP);
    }

    // ---------------- 描画 ----------------

    function onUpdate(dc as Dc) as Void {
        var bg = bgColor();
        var fg = Graphics.COLOR_WHITE;

        // 背景塗りつぶし
        dc.setColor(fg, bg);
        dc.clear();

        var w  = dc.getWidth();
        var h  = dc.getHeight();
        var cx = w / 2;

        // フェーズ名（上部）
        dc.setColor(fg, Graphics.COLOR_TRANSPARENT);
        dc.drawText(cx, (h * 0.16).toNumber(), Graphics.FONT_MEDIUM,
                    phaseLabel(), Graphics.TEXT_JUSTIFY_CENTER);

        // 残り時間 mm:ss（中央・はみ出さない最大フォントを選択）
        var timeStr = _state.timeString();
        var font = pickTimeFont(dc, timeStr);
        dc.drawText(cx, h / 2, font, timeStr,
                    Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER);

        // 状態ヒント（IDLE/PAUSED）
        if (_state.isIdle()) {
            dc.drawText(cx, (h * 0.64).toNumber(), Graphics.FONT_XTINY,
                        "PRESS START", Graphics.TEXT_JUSTIFY_CENTER);
        } else if (_state.isPaused()) {
            dc.drawText(cx, (h * 0.64).toNumber(), Graphics.FONT_XTINY,
                        "PAUSED", Graphics.TEXT_JUSTIFY_CENTER);
        }

        // セット数（下部）
        var setStr = "SET " + _state.displaySet().toString() + "/" + _state.totalSets().toString();
        dc.drawText(cx, (h * 0.80).toNumber(), Graphics.FONT_SMALL,
                    setStr, Graphics.TEXT_JUSTIFY_CENTER);
    }

    // 残り時間表示用に、画面幅に収まる最大の数字フォントを選ぶ
    function pickTimeFont(dc as Dc, text as Lang.String) as Graphics.FontType {
        var fonts = [
            Graphics.FONT_NUMBER_THAI_HOT,
            Graphics.FONT_NUMBER_HOT,
            Graphics.FONT_NUMBER_MEDIUM,
            Graphics.FONT_NUMBER_MILD
        ];
        var maxW = dc.getWidth() - 24; // 左右マージン
        for (var i = 0; i < fonts.size(); i++) {
            if (dc.getTextWidthInPixels(text, fonts[i]) <= maxW) {
                return fonts[i];
            }
        }
        return Graphics.FONT_NUMBER_MILD;
    }

    // 現在のフェーズに応じた背景色（集中=赤系 / 休憩=緑系 / 長休憩=青系）
    function bgColor() as Graphics.ColorType {
        if (_state.isPaused()) {
            return Graphics.COLOR_DK_GRAY;
        }
        var p = _state.phase;
        if (p == PomodoroConfig.PHASE_WORK)        { return 0xAA0000; } // 集中（赤）
        if (p == PomodoroConfig.PHASE_SHORT_BREAK) { return 0x007733; } // 休憩（緑）
        if (p == PomodoroConfig.PHASE_LONG_BREAK)  { return 0x0055AA; } // 長休憩（青）
        return Graphics.COLOR_BLACK; // IDLE
    }

    // フェーズ名ラベル（FR165 既定フォントの確実な表示のため英字）
    function phaseLabel() as Lang.String {
        var p = _state.isPaused() ? _state.prevPhase : _state.phase;
        if (p == PomodoroConfig.PHASE_WORK)        { return "WORK"; }
        if (p == PomodoroConfig.PHASE_SHORT_BREAK) { return "BREAK"; }
        if (p == PomodoroConfig.PHASE_LONG_BREAK)  { return "LONG BREAK"; }
        return "POMODORO"; // IDLE
    }

    // ---------------- バイブ通知 ----------------

    // 遷移前後のフェーズからバイブパターンを選ぶ
    function vibrateFor(before as Lang.Number, after as Lang.Number) as Void {
        if (before == PomodoroConfig.PHASE_LONG_BREAK) {
            vibrateAllDone();            // 長休憩明け＝1サイクル全完了
        } else if (after == PomodoroConfig.PHASE_WORK) {
            vibrateWorkStart();          // 作業開始
        } else if (after == PomodoroConfig.PHASE_SHORT_BREAK) {
            vibrateBreakStart();         // 休憩開始
        } else if (after == PomodoroConfig.PHASE_LONG_BREAK) {
            vibrateLongBreak();          // 長休憩開始
        }
    }

    // 振動の共通実行（対応端末のみ）。FR165 はスピーカー非搭載のため音は使わない。
    function doVibe(profile as Lang.Array<Attention.VibeProfile>) as Void {
        if (Attention has :vibrate) {
            Attention.vibrate(profile);
        }
    }

    // 作業開始：強め1回（長め）
    function vibrateWorkStart() as Void {
        doVibe([new Attention.VibeProfile(100, 600)]);
    }

    // 休憩開始：軽め2回
    function vibrateBreakStart() as Void {
        doVibe([
            new Attention.VibeProfile(60, 200),
            new Attention.VibeProfile(0, 150),
            new Attention.VibeProfile(60, 200)
        ]);
    }

    // 長休憩開始：ゆったり3回
    function vibrateLongBreak() as Void {
        doVibe([
            new Attention.VibeProfile(80, 350),
            new Attention.VibeProfile(0, 200),
            new Attention.VibeProfile(80, 350),
            new Attention.VibeProfile(0, 200),
            new Attention.VibeProfile(80, 350)
        ]);
    }

    // 全完了：長短混合の目立つパターン
    function vibrateAllDone() as Void {
        doVibe([
            new Attention.VibeProfile(100, 600),
            new Attention.VibeProfile(0, 150),
            new Attention.VibeProfile(100, 150),
            new Attention.VibeProfile(0, 150),
            new Attention.VibeProfile(100, 150),
            new Attention.VibeProfile(0, 150),
            new Attention.VibeProfile(100, 600)
        ]);
    }
}
