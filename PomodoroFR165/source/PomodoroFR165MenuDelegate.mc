import Toybox.Lang;
import Toybox.WatchUi;

// =============================================================
// 設定メニュー（Menu2）の構築と操作。
// 項目: 作業時間 / 短休憩 / 長休憩 / セット数。
// 各項目を選ぶと値増減用の ValuePicker 画面へ遷移する。
// =============================================================

// 設定メニューを生成する。各項目の subLabel に現在値を表示。
function buildSettingsMenu() as WatchUi.Menu2 {
    var menu = new WatchUi.Menu2({:title => "SETTINGS"});
    menu.addItem(new WatchUi.MenuItem("Work (min)",
        PomodoroConfig.getSetting(PomodoroConfig.KEY_WORK).toString(),
        PomodoroConfig.KEY_WORK, null));
    menu.addItem(new WatchUi.MenuItem("Short break (min)",
        PomodoroConfig.getSetting(PomodoroConfig.KEY_SHORT).toString(),
        PomodoroConfig.KEY_SHORT, null));
    menu.addItem(new WatchUi.MenuItem("Long break (min)",
        PomodoroConfig.getSetting(PomodoroConfig.KEY_LONG).toString(),
        PomodoroConfig.KEY_LONG, null));
    menu.addItem(new WatchUi.MenuItem("Sets / cycle",
        PomodoroConfig.getSetting(PomodoroConfig.KEY_SETS).toString(),
        PomodoroConfig.KEY_SETS, null));
    return menu;
}

class SettingsMenuDelegate extends WatchUi.Menu2InputDelegate {

    function initialize() {
        Menu2InputDelegate.initialize();
    }

    // 項目選択時：その項目の値を増減する ValuePicker を開く
    function onSelect(item as WatchUi.MenuItem) as Void {
        var key = item.getId() as Lang.String;
        var current = PomodoroConfig.getSetting(key);
        var picker = new ValuePickerView(
            item.getLabel(),
            current,
            PomodoroConfig.minFor(key),
            PomodoroConfig.maxFor(key)
        );
        WatchUi.pushView(picker, new ValuePickerDelegate(picker, key, item), WatchUi.SLIDE_LEFT);
    }
}
