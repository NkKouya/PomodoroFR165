import Toybox.Application;
import Toybox.Lang;
import Toybox.WatchUi;

// =============================================================
// アプリ本体。起動時のエントリポイント。
// View を生成し、その View を参照する Delegate を組にして返す。
// =============================================================
class PomodoroFR165App extends Application.AppBase {

    function initialize() {
        AppBase.initialize();
    }

    function onStart(state as Dictionary?) as Void {
    }

    function onStop(state as Dictionary?) as Void {
    }

    // 初期画面（View と入力 Delegate）を返す
    function getInitialView() as [WatchUi.Views] or [WatchUi.Views, WatchUi.InputDelegates] {
        var view = new PomodoroFR165View();
        var delegate = new PomodoroFR165Delegate(view);
        return [view, delegate];
    }
}

function getApp() as PomodoroFR165App {
    return Application.getApp() as PomodoroFR165App;
}
