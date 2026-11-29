//
//  NoIconHighlight — Tweak.x
//  目标：iOS 15.4.1 / Dopamine (rootless)
//  效果：点按桌面图标不再变黑/压暗
//
//  注入验证：dylib 一旦被注入 SpringBoard，屏幕顶部会出现一条红色横幅，
//  写明"已注入"。重复显示 4 次（每 3 秒），确保 window 就绪后一定能看到。
//  看到横幅 = 注入成功；没有 = 注入失败。无需看日志或找文件。
//

#import <UIKit/UIKit.h>
#import <objc/runtime.h>

static NSString *const kDomain = @"com.roxy.noiconhighlight";
static BOOL nihEnabled = YES;

static void NIHReloadPrefs() {
    CFPreferencesAppSynchronize((__bridge CFStringRef)kDomain);
    CFPropertyListRef raw = CFPreferencesCopyAppValue(
        CFSTR("enabled"), (__bridge CFStringRef)kDomain);
    if (raw && CFGetTypeID(raw) == CFBooleanGetTypeID()) {
        nihEnabled = CFBooleanGetValue((CFBooleanRef)raw);
    } else {
        nihEnabled = YES;
    }
    if (raw) CFRelease(raw);
}

// 在屏幕顶部加一条红色横幅，证明 tweak 已注入
static void NIHShowBanner(void) {
    // SpringBoard 用传统 keyWindow/windows 最可靠；新 API 在 SpringBoard
    // 这种特殊进程里拿不到 window。临时关闭弃用警告（本工程 -Werror）。
#pragma clang diagnostic push
#pragma clang diagnostic ignored "-Wdeprecated-declarations"
    UIApplication *app = [UIApplication sharedApplication];
    if (!app) return;
    UIWindow *win = app.keyWindow;
    if (!win && app.windows.count) win = app.windows.firstObject;
#pragma clang diagnostic pop
    if (!win) return;

    static NSInteger bannerTag = 918273;
    if ([win viewWithTag:bannerTag]) return;

    CGFloat w = win.bounds.size.width;
    UIView *banner = [[UIView alloc] initWithFrame:CGRectMake(0, 60, w, 64)];
    banner.backgroundColor = [UIColor colorWithRed:0.85 green:0.10 blue:0.10 alpha:0.96];
    banner.tag = bannerTag;

    UILabel *label = [[UILabel alloc] initWithFrame:CGRectInset(banner.bounds, 12, 6)];
    label.text = @"NoIconHighlight 已注入";
    label.textColor = [UIColor whiteColor];
    label.textAlignment = NSTextAlignmentCenter;
    label.font = [UIFont boldSystemFontOfSize:17];
    label.adjustsFontSizeToFitWidth = YES;
    [banner addSubview:label];

    [win addSubview:banner];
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

    // 延迟多次尝试显示横幅，避免 window 尚未就绪
    for (int i = 1; i <= 4; i++) {
        dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(i * 3 * NSEC_PER_SEC)),
                       dispatch_get_main_queue(), ^{
            NIHShowBanner();
        });
    }
}

// ---------- SBIconImageView：暗化遮罩的来源 ----------
%hook SBIconImageView

- (id)darkeningOverlayImage {
    if (nihEnabled) return nil;
    return %orig;
}

- (void)setHighlighted:(BOOL)highlighted {
    %orig(nihEnabled ? NO : highlighted);
}

%end

// ---------- SBIconView：多重拦截 ----------
%hook SBIconView

- (void)setHighlighted:(BOOL)highlighted delayUnhighlight:(BOOL)delayUnhighlight {
    %orig(nihEnabled ? NO : highlighted, delayUnhighlight);
}

- (void)setHighlighted:(BOOL)highlighted {
    %orig(nihEnabled ? NO : highlighted);
}

%end
