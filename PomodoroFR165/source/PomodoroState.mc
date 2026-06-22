import Toybox.Lang;

// =============================================================
// タイマーの状態（フェーズ・残り時間・完了セット数）を管理するクラス。
// 描画やボタン処理には依存しない純粋なロジック層。
// =============================================================
class PomodoroState {

    public var phase as Lang.Number;             // 現在のフェーズ（PomodoroConfig.PHASE_*）
    public var prevPhase as Lang.Number;         // 一時停止前のフェーズ（再開用）
    public var remainingSec as Lang.Number;      // 現フェーズの残り秒数
    public var completedWorkSets as Lang.Number; // 現サイクルで完了した作業セット数

    // 設定値（分・セット数）。宣言時はデフォルト、initialize で Storage 値に上書き。
    private var _workMin as Lang.Number = PomodoroConfig.DEFAULT_WORK_MIN;
    private var _shortMin as Lang.Number = PomodoroConfig.DEFAULT_SHORT_MIN;
    private var _longMin as Lang.Number = PomodoroConfig.DEFAULT_LONG_MIN;
    private var _setsBeforeLong as Lang.Number = PomodoroConfig.DEFAULT_SETS;

    // 初期化：設定値をロードし IDLE 状態にする
    function initialize() {
        loadSettings();
        phase = PomodoroConfig.PHASE_IDLE;
        prevPhase = PomodoroConfig.PHASE_WORK;
        completedWorkSets = 0;
        remainingSec = phaseDurationSec(PomodoroConfig.PHASE_WORK);
    }

    // Storage から設定値を読み込む（設定画面で変更後の再反映にも使う）
    function loadSettings() as Void {
        _workMin        = PomodoroConfig.getSetting(PomodoroConfig.KEY_WORK);
        _shortMin       = PomodoroConfig.getSetting(PomodoroConfig.KEY_SHORT);
        _longMin        = PomodoroConfig.getSetting(PomodoroConfig.KEY_LONG);
        _setsBeforeLong = PomodoroConfig.getSetting(PomodoroConfig.KEY_SETS);
    }

    // 指定フェーズの長さ（秒）を設定値から算出
    function phaseDurationSec(p as Lang.Number) as Lang.Number {
        var unit = PomodoroConfig.unitSeconds();
        if (p == PomodoroConfig.PHASE_SHORT_BREAK) { return _shortMin * unit; }
        if (p == PomodoroConfig.PHASE_LONG_BREAK)  { return _longMin * unit; }
        return _workMin * unit; // WORK / その他は作業時間
    }

    // カウントダウン中（作業/休憩/長休憩のいずれか）か
    function isRunning() as Lang.Boolean {
        return phase == PomodoroConfig.PHASE_WORK
            || phase == PomodoroConfig.PHASE_SHORT_BREAK
            || phase == PomodoroConfig.PHASE_LONG_BREAK;
    }

    function isPaused() as Lang.Boolean {
        return phase == PomodoroConfig.PHASE_PAUSED;
    }

    function isIdle() as Lang.Boolean {
        return phase == PomodoroConfig.PHASE_IDLE;
    }

    // 1秒経過処理。残りが 0 になったら（フェーズ終了）true を返す。
    function tick() as Lang.Boolean {
        if (!isRunning()) {
            return false;
        }
        if (remainingSec > 0) {
            remainingSec -= 1;
        }
        return remainingSec <= 0;
    }

    // 次フェーズへ遷移し、遷移後のフェーズを返す。
    // Work →（4セット未満）ShortBreak /（4セット到達）LongBreak
    // ShortBreak → Work
    // LongBreak → Work（セット数リセット＝1サイクル完了）
    function advancePhase() as Lang.Number {
        if (phase == PomodoroConfig.PHASE_WORK) {
            completedWorkSets += 1;
            if (completedWorkSets >= _setsBeforeLong) {
                phase = PomodoroConfig.PHASE_LONG_BREAK;
            } else {
                phase = PomodoroConfig.PHASE_SHORT_BREAK;
            }
        } else if (phase == PomodoroConfig.PHASE_SHORT_BREAK) {
            phase = PomodoroConfig.PHASE_WORK;
        } else if (phase == PomodoroConfig.PHASE_LONG_BREAK) {
            completedWorkSets = 0; // 1サイクル完了 → セット数リセット
            phase = PomodoroConfig.PHASE_WORK;
        }
        remainingSec = phaseDurationSec(phase);
        return phase;
    }

    // 開始 / 一時停止からの再開
    function start() as Void {
        if (phase == PomodoroConfig.PHASE_IDLE) {
            completedWorkSets = 0;
            phase = PomodoroConfig.PHASE_WORK;
            remainingSec = phaseDurationSec(phase);
        } else if (phase == PomodoroConfig.PHASE_PAUSED) {
            phase = prevPhase; // 一時停止前のフェーズへ復帰
        }
    }

    // 一時停止
    function pause() as Void {
        if (isRunning()) {
            prevPhase = phase;
            phase = PomodoroConfig.PHASE_PAUSED;
        }
    }

    // 現フェーズをスキップして次へ。遷移後フェーズを返す。
    function skip() as Lang.Number {
        if (phase == PomodoroConfig.PHASE_PAUSED) {
            phase = prevPhase; // 一時停止中なら元フェーズ基準でスキップ
        }
        if (phase == PomodoroConfig.PHASE_IDLE) {
            return phase; // 未開始時は何もしない
        }
        return advancePhase();
    }

    // 全リセット：設定を読み直して IDLE に戻す
    function reset() as Void {
        loadSettings();
        phase = PomodoroConfig.PHASE_IDLE;
        completedWorkSets = 0;
        remainingSec = phaseDurationSec(PomodoroConfig.PHASE_WORK);
    }

    // 残り時間を mm:ss 文字列で返す
    function timeString() as Lang.String {
        var s = remainingSec;
        if (s < 0) { s = 0; }
        var mm = s / 60;
        var ss = s % 60;
        return mm.format("%02d") + ":" + ss.format("%02d");
    }

    // 表示用：現在のセット番号（1始まり）
    // WORK中は進行中セット、休憩中は直前に完了したセット番号を表す。
    function displaySet() as Lang.Number {
        var ph = isPaused() ? prevPhase : phase;
        if (ph == PomodoroConfig.PHASE_WORK) {
            var n = completedWorkSets + 1;
            return (n > _setsBeforeLong) ? _setsBeforeLong : n;
        }
        if (ph == PomodoroConfig.PHASE_SHORT_BREAK || ph == PomodoroConfig.PHASE_LONG_BREAK) {
            return completedWorkSets;
        }
        return completedWorkSets + 1; // IDLE
    }

    // 総セット数（長休憩までの作業回数）
    function totalSets() as Lang.Number {
        return _setsBeforeLong;
    }
}
