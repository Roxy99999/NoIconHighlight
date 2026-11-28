//
//  NoIconHighlight — Tweak.x
//  目标：iOS 15.4.1 / Dopamine (rootless)
//  效果：点按桌面图标不再变黑/压暗
//
//  诊断机制：
//    %ctor 一旦执行，就往偏好域 com.roxy.noiconhighlight 写入
//    injected=YES 和时间戳。设置面板直接读这些键显示"注入成功"，
//    这样打开设置页就能判断 dylib 是否真的进了 SpringBoard，
//    不用再去 /var/jb/tmp 找文件。
//    同时把诊断写日志到 /var/mobile/Library/ 和 /tmp/ 两处可靠路径。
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

// 写"注入证明"到偏好域（设置面板会读它并显示）
static void NIHMarkInjected(void) {
    CFPreferencesSetAppValue(CFSTR("injected"), kCFBooleanTrue,
                             (__bridge CFStringRef)kDomain);
    CFPreferencesSetAppValue(CFSTR("hookActive"), kCFBooleanTrue,
                             (__bridge CFStringRef)kDomain);
    CFPreferencesAppSynchronize((__bridge CFStringRef)kDomain);
}

// 双路径写日志，避免单一目录不可写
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

// dump 图标相关类的真实方法，写进日志
static void NIHDumpClasses(void) {
    NSMutableString *s = [NSMutableString string];
    [s appendFormat:@"ctor ran, enabled=%@\n", nihEnabled ? @"YES" : @"NO"];
    NSArray *names = @[ @"SBIconView", @"SBIconImageView" ];
    for (NSString *name in names) {
        Class c = objc_getClass(name.UTF8String);
        [s appendFormat:@"CLASS %@: %@\n", name, c ? @"FOUND" : @"MISSING"];
        if (!c) continue;
        [s appendString:@"METHODS:\n"];
        unsigned int n = 0;
        Method *ms = class_copyMethodList(c, &n);
        for (unsigned int i = 0; i < n; i++) {
            [s appendFormat:@"  %s\n", sel_getName(method_getName(ms[i]))];
        }
        free(ms);
    }
    NIHLog(s);
}

%ctor {
    NIHReloadPrefs();
    NIHMarkInjected();
    NIHLog(@"CTOR EXECUTED — tweak injected into SpringBoard");

    CFNotificationCenterAddObserver(
        CFNotificationCenterGetDarwinNotifyCenter(),
        NULL,
        (CFNotificationCallback)NIHReloadPrefs,
        CFSTR("com.roxy.noiconhighlight/prefschanged"),
        NULL,
        CFNotificationSuspensionBehaviorDeliverImmediately);

    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, 5 * NSEC_PER_SEC),
                   dispatch_get_global_queue(DISPATCH_QUEUE_PRIORITY_DEFAULT, 0), ^{
        NIHDumpClasses();
    });
}

// ---------- SBIconImageView：暗化遮罩的真正来源 ----------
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
