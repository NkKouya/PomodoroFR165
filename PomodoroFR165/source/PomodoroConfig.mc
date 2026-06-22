import Toybox.Lang;
import Toybox.Application;

// =============================================================
// ポモドーロ全体で共有する定数・フェーズ定義・設定値アクセスを
// まとめたモジュール。マジックナンバーはここに集約する。
// =============================================================
module PomodoroConfig {

    // ----- フェーズ定義（enum 的に管理）-----
    enum Phase {
        PHASE_IDLE = 0,        // 停止中（未開始）
        PHASE_WORK,            // 作業中
        PHASE_SHORT_BREAK,     // 短休憩
        PHASE_LONG_BREAK,      // 長休憩
        PHASE_PAUSED           // 一時停止中
    }

    // ----- デフォルト設定値（分・セット数）-----
    const DEFAULT_WORK_MIN  = 25;   // 作業時間（分）
    const DEFAULT_SHORT_MIN = 5;    // 短休憩（分）
    const DEFAULT_LONG_MIN  = 15;   // 長休憩（分）
    const DEFAULT_SETS      = 4;    // 長休憩までに行う作業セット数

    // ----- 設定の許容範囲 -----
    const MIN_MINUTES = 1;
    const MAX_MINUTES = 60;
    const MIN_SETS    = 1;
    const MAX_SETS    = 10;

    // ----- Application.Storage のキー -----
    const KEY_WORK  = "workMin";
    const KEY_SHORT = "shortMin";
    const KEY_LONG  = "longMin";
    const KEY_SETS  = "sets";

    // ----- デバッグ用フラグ -----
    // true にすると「分」を「秒」とみなし、全フェーズ遷移を高速に確認できる。
    // 実機リリース時は必ず false に戻すこと。
    const DEBUG_FAST = false;

    // 1単位あたりの秒数（通常=60秒, デバッグ時=1秒）
    function unitSeconds() as Lang.Number {
        return DEBUG_FAST ? 1 : 60;
    }

    // Storage から設定値を取得する。未保存ならデフォルトを返す。
    function getSetting(key as Lang.String) as Lang.Number {
        var v = Application.Storage.getValue(key);
        if (v instanceof Lang.Number) {
            return v;
        }
        if (key.equals(KEY_WORK))  { return DEFAULT_WORK_MIN; }
        if (key.equals(KEY_SHORT)) { return DEFAULT_SHORT_MIN; }
        if (key.equals(KEY_LONG))  { return DEFAULT_LONG_MIN; }
        if (key.equals(KEY_SETS))  { return DEFAULT_SETS; }
        return 0;
    }

    // キーごとの最小値（セット数のみ別範囲）
    function minFor(key as Lang.String) as Lang.Number {
        return key.equals(KEY_SETS) ? MIN_SETS : MIN_MINUTES;
    }

    // キーごとの最大値
    function maxFor(key as Lang.String) as Lang.Number {
        return key.equals(KEY_SETS) ? MAX_SETS : MAX_MINUTES;
    }
}
