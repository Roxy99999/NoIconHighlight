#import "NoIconHighlightRootListController.h"
#import <UIKit/UIKit.h>

@implementation NoIconHighlightRootListController

// 明确告诉 PSListController 从本 bundle 里找 Root.plist。
// PreferenceLoader 用 isController 方式加载时，某些 iOS 版本上 bundle 不会
// 自动指向偏好包，导致 loadSpecifiersFromPlistName 找不到文件、返回空数组。
- (NSBundle *)bundle {
    return [NSBundle bundleForClass:[self class]];
}

// 读偏好域里的诊断字符串，读不到返回 fallback
static NSString *NIHReadStr(CFStringRef key, NSString *fallback) {
    CFPreferencesAppSynchronize(CFSTR("com.roxy.noiconhighlight"));
    CFPropertyListRef raw = CFPreferencesCopyAppValue(
        key, CFSTR("com.roxy.noiconhighlight"));
    NSString *out = nil;
    if (raw && CFGetTypeID(raw) == CFStringGetTypeID()) {
        out = (__bridge NSString *)raw;
    }
    if (raw) CFRelease(raw);
    return out.length ? out : fallback;
}

// 关键：必须写进父类真实的 _specifiers ivar。PSListController 的表格数据源
// 直接读这个 ivar；写进自定义 ivar 的话页面能打开但一行都不显示。
- (NSArray *)specifiers {
    if (!_specifiers) {
        _specifiers = [self loadSpecifiersFromPlistName:@"Root" target:self];
    }

    // 每次进页面都重新读，拿到最新的 hook 命中次数。
    // 状态同时写进 label 和 value：PSTitleValueCell 的 value 可能被
    // defaults 空值冲掉，但 label 是静态文本，一定显示。
    NSString *status = NIHReadStr(CFSTR("injectedStatus"), @"未注入（tweak 未加载）");
    NSString *hits = NIHReadStr(CFSTR("hookHits"), @"0");

    for (PSSpecifier *sp in _specifiers) {
        NSString *sid = [sp propertyForKey:@"id"];
        if ([sid isEqualToString:@"injectStatus"]) {
            [sp setProperty:status forKey:@"value"];
            [sp setProperty:[@"注入状态 · " stringByAppendingString:status] forKey:@"label"];
        } else if ([sid isEqualToString:@"hookHitsRow"]) {
            [sp setProperty:hits forKey:@"value"];
            [sp setProperty:[@"Hook 命中 · " stringByAppendingString:hits] forKey:@"label"];
        }
    }
    return _specifiers;
}

// 每次页面出现时刷新表格，让命中次数实时更新
- (void)viewWillAppear:(BOOL)animated {
    [super viewWillAppear:animated];
    [self reloadSpecifiers];
}

// 「关注插件作者」点击：先尝试用 scheme 打开酷安 App，
// 打不开（未安装 / scheme 不支持）则回退到网页链接。
// 网页链接 http://www.coolapk.com/u/3537755 带 Universal Link：
// 装了酷安会自动跳进 App，没装就留在 Safari 打开页面。
- (void)followAuthor {
    NSURL *appURL = [NSURL URLWithString:@"coolmarket://u/3537755"];
    NSURL *webURL = [NSURL URLWithString:@"http://www.coolapk.com/u/3537755"];
    UIApplication *app = [UIApplication sharedApplication];

    // 不依赖 canOpenURL（在设置 App 宿主里会受白名单限制返回 NO）。
    // 直接尝试 scheme，用 completionHandler 判断结果，失败则回退网页。
    [app openURL:appURL options:@{} completionHandler:^(BOOL success) {
        if (!success) {
            dispatch_async(dispatch_get_main_queue(), ^{
                [app openURL:webURL options:@{} completionHandler:nil];
            });
        }
    }];
}

@end
