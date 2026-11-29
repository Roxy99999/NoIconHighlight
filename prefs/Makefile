# 子工程被 aggregate.mk 用 make -C 调用时，必须自行初始化 Theos 环境，
# 否则 $(THEOS_MAKE_PATH) 为空，include 会失败并报 version mismatch。
include $(THEOS)/makefiles/common.mk

# 偏好面板在「设置」App 内加载。iPhone 12 mini 是 A14（arm64e），
# 「设置」进程和 SpringBoard 一样是 arm64e 二进制，不会加载纯 arm64 的 Mach-O。
# 纯 arm64 bundle 会报「未能载入软件包，因为它已损坏或丢失必要的资源」。
# 必须和主 tweak 一样编成 arm64 + arm64e 的 fat bundle。
# Dopamine 下 ldid 伪签名的 arm64e slice 已由主 tweak 验证可正常运行，
# 因此偏好面板使用 arm64e slice 同样安全。
ARCHS = arm64 arm64e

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
