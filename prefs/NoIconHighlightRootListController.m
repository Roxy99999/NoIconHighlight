#import "NoIconHighlightRootListController.h"
#import <UIKit/UIKit.h>

// 不使用 PSListController 的私有 ivar（它的内存布局在不同 iOS 版本会变），
// 自己声明一个 ivar 缓存 specifier，保证 ABI 安全。
@interface NoIconHighlightRootListController () {
    NSArray *_nihSpecifiers;
}
@end

@implementation NoIconHighlightRootListController

- (NSArray *)specifiers {
    if (!_nihSpecifiers) {
        _nihSpecifiers = [self loadSpecifiersFromPlistName:@"Root" target:self];
    }
    return _nihSpecifiers;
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
