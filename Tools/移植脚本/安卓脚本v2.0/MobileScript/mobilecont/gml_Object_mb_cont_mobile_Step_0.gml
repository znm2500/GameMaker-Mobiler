if (global.mobile_room_speed_keep_60 == 1)
    room_speed = 60;

if (global.ui_state != 1)
{
    //虚拟按键坐标按640x480设计。把GUI层按屏幕实际分辨率等比缩放并居中，
    //这样游戏内部分辨率再低，按键也不会跟着被放大到显示不完整；
    //绘制和device_mouse_x/y_to_gui触摸判定共用同一套GUI坐标，不用改各按键的写死坐标。
    var _display_width = display_get_width();
    var _display_height = display_get_height();

    if (_display_width > 0 && _display_height > 0)
    {
        var _gui_scale = min(_display_width / 640, _display_height / 480);
        var _expected_gui_width = _display_width / _gui_scale;
        var _expected_gui_height = _display_height / _gui_scale;

        //首次显示、屏幕尺寸变化（如旋转屏幕），或游戏自己改过GUI尺寸时重新适配
        if (global.mobile_gui_applied == 0
            || global.mobile_gui_display_width != _display_width
            || global.mobile_gui_display_height != _display_height
            || abs(display_get_gui_width() - _expected_gui_width) > 1
            || abs(display_get_gui_height() - _expected_gui_height) > 1)
        {
            display_set_gui_maximise(_gui_scale, _gui_scale,
                (_display_width - (640 * _gui_scale)) / 2,
                (_display_height - (480 * _gui_scale)) / 2);
            global.mobile_gui_applied = 1;
            global.mobile_gui_display_width = _display_width;
            global.mobile_gui_display_height = _display_height;
        }
    }
}
else if (global.mobile_gui_applied == 1)
{
    //关闭虚拟按键后恢复游戏原本的GUI，避免影响游戏自己的界面
    display_set_gui_maximise(-1, -1);
    if (global.mobile_gui_original_width > 0 && global.mobile_gui_original_height > 0)
        display_set_gui_size(global.mobile_gui_original_width, global.mobile_gui_original_height);
    global.mobile_gui_applied = 0;
    global.mobile_gui_display_width = 0;
    global.mobile_gui_display_height = 0;
}
