TARGET := iphone:clang:latest:15.0
ARCHS := arm64
THEOS_PACKAGE_SCHEME ?= rootless

include $(THEOS)/makefiles/common.mk

BUNDLE_NAME = XResStretchPrefs

XResStretchPrefs_FILES = XResRootListController.m XResPreviewCell.m
XResStretchPrefs_FRAMEWORKS = UIKit CoreGraphics QuartzCore
XResStretchPrefs_LDFLAGS = -Wl,-undefined,dynamic_lookup
XResStretchPrefs_INSTALL_PATH = /Library/PreferenceBundles
XResStretchPrefs_CFLAGS = -fobjc-arc -Wall

include $(THEOS_MAKE_PATH)/bundle.mk
