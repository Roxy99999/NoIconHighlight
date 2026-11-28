#import <UIKit/UIKit.h>

// 说明：
// PSListController 在运行时由「设置」App 加载的 Preferences.framework 提供。
// 这里只做最小声明，不 import <Preferences/PSListController.h>，也不链接
// Preferences 私有框架 —— GitHub Actions 的 macos-latest 会把 Theos 的
// `latest` SDK 解析成 Xcode SDK，里面没有 Preferences.tbd，导致
// `ld: framework 'Preferences' not found`。
//
// Objective-C 类引用是运行时动态解析的，因此不链接也能正常继承。
@interface PSListController : UITableViewController
- (NSArray *)loadSpecifiersFromPlistName:(NSString *)name target:(id)target;
@end

@interface NoIconHighlightRootListController : PSListController
- (void)followAuthor;
@end
