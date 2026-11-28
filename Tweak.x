//
//  NoIconHighlight — Tweak.x
//  目标：iOS 15.4.1 / Dopamine（rootless）
//  效果：点按桌面图标的瞬间，图标不再因为点按而变黑/压暗
//
//  本版改动：
//    1) 真正的暗化遮罩来自 SBIconImageView 的 -darkeningOverlayImage，返回 nil 即无暗化
//    2) SBIconImageView 的 highlighted 也强制为 NO
//    3) 保留 SBIconView 上原有的多重拦截
//    4) 启动后写诊断文件到 /var/jb/tmp/，用于确认注入和抓取真实方法名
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
        nihEnabled = YES;
    }
    if (raw) CFRelease(raw);
}

static NSString *NIHDiagDir(void) {
    NSString *dir = @"/var/jb/tmp";
    [[NSFileManager defaultManager] createDirectoryAtPath:dir
                                    withIntermediateDirectories:YES
                                                     attributes:nil
                                                          error:nil];
    return dir;
}

// 把 SpringBoard 里图标相关类的真实方法/ivar 写出来，供排查
static void NIHWriteDiagnostic(void) {
    NSMutableString *s = [NSMutableString string];
    [s appendString:@"=== NoIconHighlight Diagnostic ===\n"];
    [s appendFormat:@"Date: %@\n", [NSDate date]];
    [s appendFormat:@"Enabled: %@\n", nihEnabled ? @"YES" : @"NO"];

    NSArray *names = @[ @"SBIconView", @"SBIconImageView", @"SBIconImageContainerView" ];
    for (NSString *name in names) {
        Class c = objc_getClass(name.UTF8String);
        [s appendFormat:@"\nCLASS %@: %@\n", name, c ? @"FOUND" : @"MISSING"];
        if (!c) continue;

        [s appendString:@"METHODS:\n"];
        unsigned int n = 0;
        Method *ms = class_copyMethodList(c, &n);
        for (unsigned int i = 0; i < n; i++) {
            [s appendFormat:@"  %s  %s\n",
                sel_getName(method_getName(ms[i])),
                method_getTypeEncoding(ms[i]) ? method_getTypeEncoding(ms[i]) : ""];
        }
        free(ms);

        [s appendString:@"IVARS:\n"];
        n = 0;
        Ivar *ivs = class_copyIvarList(c, &n);
        for (unsigned int i = 0; i < n; i++) {
            [s appendFormat:@"  %s  %s\n", ivar_getName(ivs[i]), ivar_getTypeEncoding(ivs[i])];
        }
        free(ivs);
    }

    NSString *dir = NIHDiagDir();
    [s writeToFile:[dir stringByAppendingPathComponent:@"nih_diag.txt"]
       atomically:YES
         encoding:NSUTF8StringEncoding
            error:nil];
}

%ctor {
    // 这个标记文件只要存在，就说明 tweak 确实注入了 SpringBoard
    NSString *dir = NIHDiagDir();
    [@"CTOR executed — tweak injected\n" writeToFile:[dir stringByAppendingPathComponent:@"nih_loaded.txt"]
                                          atomically:YES
                                            encoding:NSUTF8StringEncoding
                                               error:nil];

    NIHReloadPrefs();
    CFNotificationCenterAddObserver(
        CFNotificationCenterGetDarwinNotifyCenter(),
        NULL,
        (CFNotificationCallback)NIHReloadPrefs,
        CFSTR("com.roxy.noiconhighlight/prefschanged"),
        NULL,
        CFNotificationSuspensionBehaviorDeliverImmediately);

    // 延迟抓类信息，避免 SpringBoard 刚启动时类还没就绪
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, 5 * NSEC_PER_SEC),
                   dispatch_get_global_queue(DISPATCH_QUEUE_PRIORITY_DEFAULT, 0), ^{
        NIHWriteDiagnostic();
    });
}

// ---------- 关键：暗化遮罩在 SBIconImageView 上 ----------
%hook SBIconImageView

// iOS 上图标按压变暗就是这层 overlay 图片，返回 nil 等于没有暗化图
- (id)darkeningOverlayImage {
    if (nihEnabled) return nil;
    return %orig;
}

// 图片视图自身的 highlighted 也拦掉
- (void)setHighlighted:(BOOL)highlighted {
    %orig(nihEnabled ? NO : highlighted);
}

%end

// ---------- 原有 SBIconView 多重拦截，继续保留 ----------
%hook SBIconView

- (void)setHighlighted:(BOOL)highlighted delayUnhighlight:(BOOL)delayUnhighlight {
    %orig(nihEnabled ? NO : highlighted, delayUnhighlight);
}

- (void)setHighlighted:(BOOL)highlighted {
    %orig(nihEnabled ? NO : highlighted);
}

%end
