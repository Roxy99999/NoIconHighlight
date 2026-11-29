//
//  NoIconHighlight — Tweak.x
//  目标：iOS 15.4.1 / Dopamine (rootless)
//  效果：点按桌面图标不再变黑/压暗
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
