//
//  NoIconHighlight — Tweak.x
//  目标：iOS 15.4.1 / Dopamine (rootless)
//  效果：点按桌面图标不再变黑/压暗
//
//  诊断机制（设置面板直接显示，不用找文件）：
//    injectedStatus : %ctor 执行时写 "注入成功" —— 判断 dylib 是否进 SpringBoard
//    hookHits       : 图标 hook 被调用的累计次数 —— 判断 hook 是否真的拦到图标
//    两者结合一次定位问题在"注入"还是"hook 方法"。
//

#import <UIKit/UIKit.h>
#import <objc/runtime.h>

static NSString *const kDomain = @"com.roxy.noiconhighlight";

static BOOL nihEnabled = YES;
static int hookHits = 0;

static void NIHWriteStr(CFStringRef key, CFStringRef value) {
    CFPreferencesSetAppValue(key, value, (__bridge CFStringRef)kDomain);
    CFPreferencesAppSynchronize((__bridge CFStringRef)kDomain);
}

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

// 每次图标相关 hook 被调用就 +1，写进偏好域供设置页显示
static void NIHHit(void) {
    hookHits++;
    NSString *s = [NSString stringWithFormat:@"%d", hookHits];
    NIHWriteStr(CFSTR("hookHits"), (__bridge CFStringRef)s);
}

// 双路径日志（兜底，设置页显示是主路径）
static void NIHLog(NSString *line) {
    NSString *msg = [NSString stringWithFormat:@"[NIH] %@\n", line];
    NSArray *paths = @[
        @"/var/mobile/Library/nih_diag.txt",
        @"/tmp/nih_diag.txt"
    ];
    for (NSString *p in paths) {
        NSFileHandle *fh = [NSFileHandle fileHandleForWritingAtPath:p];
        if (fh) {
            [fh seekToEndOfFile];
            [fh writeData:[msg dataUsingEncoding:NSUTF8StringEncoding]];
            [fh closeFile];
        } else {
            [msg writeToFile:p atomically:YES encoding:NSUTF8StringEncoding error:nil];
        }
    }
    NSLog(@"%@", msg);
}

%ctor {
    NIHReloadPrefs();
    NIHWriteStr(CFSTR("injectedStatus"), CFSTR("注入成功"));
    NIHWriteStr(CFSTR("hookHits"), CFSTR("0"));
    NIHLog(@"CTOR EXECUTED — tweak injected into SpringBoard");

    CFNotificationCenterAddObserver(
        CFNotificationCenterGetDarwinNotifyCenter(),
        NULL,
        (CFNotificationCallback)NIHReloadPrefs,
        CFSTR("com.roxy.noiconhighlight/prefschanged"),
        NULL,
        CFNotificationSuspensionBehaviorDeliverImmediately);
}

// ---------- SBIconImageView：暗化遮罩的来源 ----------
%hook SBIconImageView

- (id)darkeningOverlayImage {
    NIHHit();
    if (nihEnabled) return nil;
    return %orig;
}

- (void)setHighlighted:(BOOL)highlighted {
    NIHHit();
    %orig(nihEnabled ? NO : highlighted);
}

%end

// ---------- SBIconView：多重拦截 ----------
%hook SBIconView

- (void)setHighlighted:(BOOL)highlighted delayUnhighlight:(BOOL)delayUnhighlight {
    NIHHit();
    %orig(nihEnabled ? NO : highlighted, delayUnhighlight);
}

- (void)setHighlighted:(BOOL)highlighted {
    NIHHit();
    %orig(nihEnabled ? NO : highlighted);
}

%end
