#import <UIKit/UIKit.h>

// PSSpecifier 最小声明（运行时由 Preferences.framework 提供）
@interface PSSpecifier : NSObject
- (id)propertyForKey:(NSString *)key;
- (void)setProperty:(id)value forKey:(NSString *)key;
@end

// iOS Preferences framework 的真实继承链：
//   PSViewController : UIViewController
//   PSListController : PSViewController
// 云端 SDK 没有这些私有头文件，这里做最小声明；符号在运行时由「设置」App
// 里的 Preferences.framework 提供（Makefile 里用 -undefined dynamic_lookup）。
@interface PSViewController : UIViewController
@end

@interface PSListController : PSViewController {
@protected
    // 关键：这是 PSListController 内部的真实 ivar。表格数据源直接读它，
    // 所以 specifiers 必须写进这个 ivar，不能换成自己声明的 ivar，
    // 否则页面能打开但一行都不显示。
    NSArray *_specifiers;
}
- (NSBundle *)bundle;
- (NSArray *)loadSpecifiersFromPlistName:(NSString *)name target:(id)target;
- (void)reloadSpecifiers;
@end

@interface NoIconHighlightRootListController : PSListController
- (void)followAuthor;
@end
