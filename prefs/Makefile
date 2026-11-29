# 子工程被 aggregate.mk 用 make -C 调用时，必须自行初始化 Theos 环境，
# 否则 $(THEOS_MAKE_PATH) 为空，include 会失败并报 version mismatch。
include $(THEOS)/makefiles/common.mk

# 偏好面板在「设置」App 内加载，此前纯 arm64 已验证可正常显示设置项。
# 面板里定义了 ObjC 类，arm64e 新 ABI 需要 PAC 签名否则可能 SIGBUS，
# 因此这里固定为纯 arm64（不跟随主工程的 arm64 arm64e）。
ARCHS = arm64

BUNDLE_NAME = NoIconHighlightPrefs
NoIconHighlightPrefs_FILES = NoIconHighlightRootListController.m
NoIconHighlightPrefs_ROOT_PATH = /Library/PreferenceBundles
NoIconHighlightPrefs_IS_PREFERENCE_BUNDLE = YES
NoIconHighlightPrefs_FRAMEWORKS = UIKit
# 不链接 Preferences 私有框架：macos-latest 上没有 Theos SDK（Xcode 26.5 里没有
# Preferences.tbd），直接 -framework Preferences 会报 framework not found。
# PSListController 在头文件中最小声明，符号交给 dyld 在运行时从「设置」App 解析，
# 这和 tweak 引用 SBIconView 等 SpringBoard 类的方式一致。
NoIconHighlightPrefs_LDFLAGS = -Wl,-undefined,dynamic_lookup
NoIconHighlightPrefs_CFLAGS = -fobjc-arc

include $(THEOS_MAKE_PATH)/bundle.mk
