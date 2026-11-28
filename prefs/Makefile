# 子工程被 aggregate.mk 用 make -C 调用时，必须自行初始化 Theos 环境，
# 否则 $(THEOS_MAKE_PATH) 为空，include 会失败并报 version mismatch。
include $(THEOS)/makefiles/common.mk

BUNDLE_NAME = NoIconHighlightPrefs
NoIconHighlightPrefs_FILES = NoIconHighlightRootListController.m
NoIconHighlightPrefs_ROOT_PATH = /Library/PreferenceBundles
NoIconHighlightPrefs_IS_PREFERENCE_BUNDLE = YES
NoIconHighlightPrefs_FRAMEWORKS = UIKit
NoIconHighlightPrefs_PRIVATE_FRAMEWORKS = Preferences
NoIconHighlightPrefs_CFLAGS = -fobjc-arc

include $(THEOS_MAKE_PATH)/bundle.mk
