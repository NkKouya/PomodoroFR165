import Toybox.Graphics;
import Toybox.WatchUi;
import Toybox.Lang;
import Toybox.Application;

// =============================================================
// 設定値を UP/DOWN で増減する画面。
// UP   : +1（onPreviousPage）
// DOWN : -1（onNextPage）
// BACK : 保存して設定メニューへ戻る（onBack）
// =============================================================
class ValuePickerView extends WatchUi.View {

    private var _title as Lang.String;
    private var _value as Lang.Number;
    private var _min as Lang.Number;
    private var _max as Lang.Number;

    function initialize(title as Lang.String,
                        value as Lang.Number, minV as Lang.Number, maxV as Lang.Number) {
        View.initialize();
        _title = title;
        _value = value;
        _min = minV;
        _max = maxV;
    }

    function getValue() as Lang.Number {
        return _value;
    }

    // +1（上限で頭打ち）
    function increment() as Void {
        if (_value < _max) {
            _value += 1;
        }
    }

    // -1（下限で頭打ち）
    function decrement() as Void {
        if (_value > _min) {
            _value -= 1;
        }
    }

    function onUpdate(dc as Dc) as Void {
        dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_BLACK);
        dc.clear();

        var w  = dc.getWidth();
        var h  = dc.getHeight();
        var cx = w / 2;

        dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_TRANSPARENT);
        // 項目名
        dc.drawText(cx, (h * 0.18).toNumber(), Graphics.FONT_SMALL,
                    _title, Graphics.TEXT_JUSTIFY_CENTER);
        // 現在値（大きく中央）
        dc.drawText(cx, h / 2, Graphics.FONT_NUMBER_HOT,
                    _value.toString(),
                    Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER);
        // 操作ヒント
        dc.drawText(cx, (h * 0.80).toNumber(), Graphics.FONT_XTINY,
                    "UP +  /  DOWN -  /  BACK save", Graphics.TEXT_JUSTIFY_CENTER);
    }
}

class ValuePickerDelegate extends WatchUi.BehaviorDelegate {

    private var _picker as ValuePickerView;
    private var _key as Lang.String;
    private var _item as WatchUi.MenuItem;

    function initialize(picker as ValuePickerView, key as Lang.String, item as WatchUi.MenuItem) {
        BehaviorDelegate.initialize();
        _picker = picker;
        _key = key;
        _item = item;
    }

    // UP：+1
    function onPreviousPage() as Lang.Boolean {
        _picker.increment();
        WatchUi.requestUpdate();
        return true;
    }

    // DOWN：-1
    function onNextPage() as Lang.Boolean {
        _picker.decrement();
        WatchUi.requestUpdate();
        return true;
    }

    // BACK：Storage に保存し、メニューの表示値を更新して戻る
    function onBack() as Lang.Boolean {
        var v = _picker.getValue();
        Application.Storage.setValue(_key, v);
        _item.setSubLabel(v.toString());
        WatchUi.popView(WatchUi.SLIDE_RIGHT);
        return true;
    }
}
