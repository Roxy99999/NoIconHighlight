//
//  NoIconHighlight — Tweak.x
//  目标：iOS 15.4.1 / Dopamine（rootless）
//  效果：点按桌面图标的瞬间，图标不再因为点按而变黑/压暗
//
//  原理（iOS 15）：
//    SpringBoard 里每个桌面 / Dock / 文件夹图标都是 SBIconView。
//    手指按下时 delegate 会调用 -setHighlighted:YES delayUnhighlight:YES，
//    进而走 -_updateIconBrightness 把 _iconImageBrightness 调低、
//    并显示 _iconDarkeningOverlay 暗化遮罩 —— 视觉上就是「变黑」。
//    这里做三重保险：
//      1) 把 setHighlighted: 的 highlighted 参数强制为 NO
//      2) 在 _updateIconBrightness 之后把亮度 ivar 强制拉回 1.0
//      3) 把 _iconDarkeningOverlay 暗化遮罩强制隐藏
//    保留原方法调用链，不破坏 SpringBoard 触摸状态机，
//    点击、长按、拖动、3D Touch 均照常工作。
//
//  设置面板：
//    偏好域 com.roxy.noiconhighlight 的 enabled 开关（默认开）。
//    设置里切换会发 Darwin 通知 com.roxy.noiconhighlight/prefschanged，
//    这里实时刷新，无需 respring。关掉即恢复原生变暗效果。
//

#import <UIKit/UIKit.h>
#import <objc/runtime.h>

static BOOL nihEnabled = YES;

static void NIHReloadPrefs() {
    CFPreferencesAppSynchronize(CFSTR("com.roxy.noiconhighlight"));
    CFPropertyListRef raw = CFPreferencesCopyAppValue(
        CFSTR("enabled"), CFSTR("com.roxy.noiconhighlight"));
    if (raw && CFGetTypeID(raw) == CFBooleanGetTypeID()) {
        nihEnabled = CFBooleanGetValue((CFBooleanRef)raw);
    } else {
        nihEnabled = YES;   // 没写过偏好时默认开启
    }
    if (raw) CFRelease(raw);
}

// 沿继承链找 ivar（ivar 可能定义在父类里）
static Ivar NIHFindIvar(Class cls, const char *name) {
    Class cur = cls;
    while (cur) {
        Ivar ivar = class_getInstanceVariable(cur, name);
        if (ivar) return ivar;
        cur = class_getSuperclass(cur);
    }
    return NULL;
}

// 强制把某个图标的暗化效果清掉
static void NHIClearDarken(id view) {
    if (!view) return;

    // 1) 亮度 ivar 强制 1.0（ivar 不存在就跳过，安全）
    Ivar bIvar = NIHFindIvar(object_getClass(view), "_iconImageBrightness");
    if (bIvar) {
        void *base = (__bridge void *)view;
        CGFloat *ptr = (CGFloat *)((char *)base + ivar_getOffset(bIvar));
        *ptr = 1.0;
    }

    // 2) 暗化遮罩强制隐藏
    Ivar oIvar = NIHFindIvar(object_getClass(view), "_iconDarkeningOverlay");
    if (oIvar) {
        id overlay = object_getIvar(view, oIvar);
        if (overlay && [overlay isKindOfClass:[UIView class]]) {
            UIView *ov = (UIView *)overlay;
            ov.hidden = YES;
            ov.alpha = 0.0;
        }
    }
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

// 触摸按下：delegate 实际调用的就是这个双参数版本
- (void)setHighlighted:(BOOL)highlighted delayUnhighlight:(BOOL)delayUnhighlight {
    %orig(nihEnabled ? NO : highlighted, delayUnhighlight);
    if (nihEnabled) NHIClearDarken(self);
}

// 单参数版本也一并拦掉（部分场景 / 老版本会走这里）
- (void)setHighlighted:(BOOL)highlighted {
    %orig(nihEnabled ? NO : highlighted);
    if (nihEnabled) NHIClearDarken(self);
}

// iOS 15 真正计算图标亮度的地方：orig 之后再强制拉回 1.0
- (void)_updateIconBrightness {
    %orig;
    if (nihEnabled) NHIClearDarken(self);
}

// 图标被复用/重新赋值时，顺手把遮罩再清一次
- (void)setIcon:(id)icon {
    %orig;
    if (nihEnabled) NHIClearDarken(self);
}

%end
