# 子工程被 aggregate.mk 用 make -C 调用时，必须自行初始化 Theos 环境，
# 否则 $(THEOS_MAKE_PATH) 为空，include 会失败并报 version mismatch。
include $(THEOS)/makefiles/common.mk

BUNDLE_NAME = NoIconHighlightPrefs
NoIconHighlightPrefs_FILES = NoIconHighlightRootListController.m
NoIconHighlightPrefs_ROOT_PATH = /Library/PreferenceBundles
NoIconHighlightPrefs_IS_PREFERENCE_BUNDLE = YES
NoIconHighlightPrefs_FRAMEWORKS = UIKit
# 不链接 Preferences 私有框架：macos-latest 的 Xcode SDK 里没有 Preferences.tbd，
# 会报 ld: framework 'Preferences' not found。PSListController 在头文件中最小声明，
# 运行时由「设置」App 提供。
NoIconHighlightPrefs_CFLAGS = -fobjc-arc

include $(THEOS_MAKE_PATH)/bundle.mk
