import Toybox.Lang;
import Toybox.WatchUi;

// =============================================================
// メイン画面のボタン入力を処理する Delegate。
// FR165 ボタン割り当て:
//   START/STOP (onSelect)       : 開始 / 一時停止 / 再開
//   BACK       (onBack)         : 全リセット（IDLE 時はアプリ終了）
//   UP  短押し (onPreviousPage) : フェーズスキップ
//   DOWN 短押し(onNextPage)     : フェーズスキップ
//   UP/MENU 長押し (onMenu)     : 設定画面を開く
// タッチのタップも onSelect 相当で拾われる。
// =============================================================
class PomodoroFR165Delegate extends WatchUi.BehaviorDelegate {

    private var _view as PomodoroFR165View;

    function initialize(view as PomodoroFR165View) {
        BehaviorDelegate.initialize();
        _view = view;
    }

    // START/STOP：開始 / 一時停止 / 再開
    function onSelect() as Lang.Boolean {
        _view.togglePlay();
        return true;
    }

    // BACK：稼働中/一時停止中はリセット。未開始(IDLE)ならアプリ終了を許可。
    function onBack() as Lang.Boolean {
        if (_view.getState().isIdle()) {
            return false; // false を返すと既定動作（アプリ終了）に委ねる
        }
        _view.doReset();
        return true;
    }

    // UP 短押し：フェーズスキップ
    function onPreviousPage() as Lang.Boolean {
        _view.doSkip();
        return true;
    }

    // DOWN 短押し：フェーズスキップ
    function onNextPage() as Lang.Boolean {
        _view.doSkip();
        return true;
    }

    // UP/MENU 長押し：設定画面
    function onMenu() as Lang.Boolean {
        _view.openSettings();
        return true;
    }
}
