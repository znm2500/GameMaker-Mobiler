//0为否，1为是
global.ui_state = 1;
global.mobile_f2 = 0;
//Joystick重开键是否开启
global.mobile_heal = 0;
//Joystick回血键是否开启
global.mobile_cn = 1;
//Joystick设置选项是否中文
global.dual_controls = 0;
//是否开启双摇杆模式
global.mobile_prioritize_display = 0;
//键盘显示优先级
//1深度-16000
//2深度-无限
global.mobile_room_speed_keep_60 = 0;
//强制给游戏设定为60帧
global.add_mobilekey = 1;
//添加mobilekey
global.Android_System_Keyboard = 0;
//添加系统键盘
global.is_ute=0;
//虚拟按键按640x480设计。记录游戏原本的GUI尺寸，
//Step事件会按屏幕实际分辨率等比缩放并居中，避免低分辨率游戏里按键被放大、显示不完整；
//关闭虚拟按键时再恢复游戏原本的GUI尺寸。
global.mobile_gui_original_width = display_get_gui_width();
global.mobile_gui_original_height = display_get_gui_height();
global.mobile_gui_applied = 0;
global.mobile_gui_display_width = 0;
global.mobile_gui_display_height = 0;
if (asset_get_index("font_mubai") >= 0)
    global.joystick_font = asset_get_index("font_mubai");
else
    global.joystick_font = 0;

ini_open("mobile_config.ini");
global.ui_state = ini_read_real("UI", "state", 1);
ini_close();

if (global.ui_state == 2)
    instance_create_depth(0, 0, 0, obj_mobilekey);
else if (global.ui_state == 3)
    instance_create_depth(0, 0, 0, obj_mobilecontrols);
else if (global.ui_state == 4)
    instance_create_depth(0, 0, 0, obj_mobilecontrols_button);
