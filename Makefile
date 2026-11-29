# ============================================================
# NoIconHighlight — rootless (Dopamine) 编译配置
# ============================================================

# 使用编译机上最新的 iOS SDK，最低部署版本 15.0（覆盖 15.4.1）
# 这样本地 Mac（SDK 15.4）和 GitHub Actions（SDK 可能更新）都能编译
TARGET := iphone:clang:latest:15.0
# 关键：iPhone 12 mini 是 A14（arm64e），SpringBoard 是 arm64e 二进制。
# arm64e 系统二进制不做 arm64 向后兼容，纯 arm64 的 dylib 会被 dyld 静默拒载，
# %ctor 永远不执行 —— 这正是"设置面板正常但 hook 完全无效"的根因。
# 必须编出 arm64 + arm64e 的 fat dylib，且需 Xcode 的 ld64（GitHub Actions 满足）。
ARCHS = arm64 arm64e

# 关键：Dopamine 是无根越狱，必须启用 rootless scheme
# Theos 会自动把 /Library 重写为 /var/jb/Library
THEOS_PACKAGE_SCHEME = rootless

include $(THEOS)/makefiles/common.mk

TWEAK_NAME = NoIconHighlight
NoIconHighlight_FILES = Tweak.x
NoIconHighlight_CFLAGS = -fobjc-arc
# rootless 下 dylib 依赖 @rpath/CydiaSubstrate.framework/CydiaSubstrate，
# 必须显式写入 rpath，否则 dyld 找不到 substrate，%ctor 不执行、tweak 形同虚设。
NoIconHighlight_LDFLAGS += -Wl,-rpath,/var/jb/usr/lib -Wl,-rpath,/var/jb/Library/Frameworks

include $(THEOS_MAKE_PATH)/tweak.mk

# 设置面板子工程
SUBPROJECTS += prefs
include $(THEOS_MAKE_PATH)/aggregate.mk

# 安装后自动 respring
after-install::
	install.exec "killall -9 SpringBoard"
