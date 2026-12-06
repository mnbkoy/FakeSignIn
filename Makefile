THEOS_PACKAGE_SCHEME = rootless
ARCHS = arm64
TARGET := iphone:clang:latest:15.0

include $(THEOS)/makefiles/common.mk

TWEAK_NAME = FakeSignIn
FakeSignIn_FILES = Tweak.x
FakeSignIn_CFLAGS = -fobjc-arc

include $(THEOS_MAKE_PATH)/tweak.mk
