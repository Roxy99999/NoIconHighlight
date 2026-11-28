# ============================================================
# NoIconHighlight — rootless (Dopamine) 编译配置
# ============================================================

# 使用编译机上最新的 iOS SDK，最低部署版本 15.0（覆盖 15.4.1）
# 这样本地 Mac（SDK 15.4）和 GitHub Actions（SDK 可能更新）都能编译
TARGET := iphone:clang:latest:15.0
ARCHS = arm64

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
