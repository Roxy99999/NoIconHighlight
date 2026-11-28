//
//  NoIconHighlight — Tweak.x
//  目标：iOS 15.4.1 / Dopamine（rootless）
//  效果：点按桌面图标的瞬间，图标不再因为点按而变黑
//
//  原理：
//    SpringBoard 里每个桌面 / Dock / 文件夹图标都是 SBIconView。
//    手指按下时，SpringBoard 通过 -[SBIconView setHighlighted:]
//    把图标切到 highlighted 状态，该状态会降低图标图片的亮度，
//    视觉上就是「变黑」。
//    这里把 highlighted 参数强制改为 NO，但保留原方法调用链，
//    因此只去掉变黑反馈，不破坏 SpringBoard 内部的触摸状态机，
//    图标的点击、长按、拖动、3D Touch 均照常工作。
//
//  设置面板：
//    从偏好域 com.roxy.noiconhighlight 读取 enabled 开关（默认开）。
//    设置里切换开关会发 Darwin 通知 com.roxy.noiconhighlight/prefschanged，
//    这里实时刷新，不需要 respring。开关关掉即恢复原生变黑效果。
//

#import <UIKit/UIKit.h>

static BOOL nihEnabled = YES;

static void NIHReloadPrefs() {
    CFPreferencesAppSynchronize(CFSTR("com.roxy.noiconhighlight"));
    CFBooleanRef value = (CFBooleanRef)CFPreferencesCopyAppValue(
        CFSTR("enabled"), CFSTR("com.roxy.noiconhighlight"));
    nihEnabled = value ? CFBooleanGetValue(value) : YES;
    if (value) CFRelease(value);
}

%ctor {
    NIHReloadPrefs();
    CFNotificationCenterAddObserver(
        CFNotificationCenterGetDarwinNotifyCenter(),
        NULL,
        (CFNotificationCallback)NIHReloadPrefs,
        CFSTR("com.roxy.noiconhighlight/prefschanged"),
        NULL,
        CFNotificationSuspensionBehaviorDeliverImmediately);
}

%hook SBIconView

// iOS 15 上按下图标主要走这个 setter
- (void)setHighlighted:(BOOL)highlighted {
    %orig(nihEnabled ? NO : highlighted);
}

// 部分场景（延迟取消高亮、文件夹内图标）走这个带参数的重载，一并拦掉
- (void)setHighlighted:(BOOL)highlighted delayUnhighlight:(BOOL)delayUnhighlight {
    %orig(nihEnabled ? NO : highlighted, delayUnhighlight);
}

%end
