APP_NAME = Git Treeline
BUNDLE_ID = com.git-treeline.menulet
BINARY = GitTreelineMenulet
BUILD_DIR = .build/apple/Products/Release
APP_BUNDLE = $(BINARY).app
DMG_NAME = GitTreelineMenulet.dmg
INSTALL_DIR = $(HOME)/Applications
VERSION ?= dev

.PHONY: build run bundle install dmg clean

build:
	swift build -c release --arch arm64 --arch x86_64

run: build
	$(BUILD_DIR)/$(BINARY)

bundle: build
	rm -rf $(APP_BUNDLE)
	mkdir -p $(APP_BUNDLE)/Contents/MacOS
	mkdir -p $(APP_BUNDLE)/Contents/Resources
	cp $(BUILD_DIR)/$(BINARY) $(APP_BUNDLE)/Contents/MacOS/
	cp Resources/Info.plist $(APP_BUNDLE)/Contents/
	cp Resources/AppIcon.icns $(APP_BUNDLE)/Contents/Resources/
	cp Resources/MenuBarIcon.png $(APP_BUNDLE)/Contents/Resources/
	cp Resources/MenuBarIcon@2x.png $(APP_BUNDLE)/Contents/Resources/
	@if [ "$(VERSION)" != "dev" ]; then \
		/usr/libexec/PlistBuddy -c "Set :CFBundleShortVersionString $(VERSION)" $(APP_BUNDLE)/Contents/Info.plist; \
	fi

DMG_APP = Git Treeline.app

dmg: bundle
	rm -f $(DMG_NAME)
	mkdir -p .dmg-stage
	cp -R $(APP_BUNDLE) ".dmg-stage/$(DMG_APP)"
	create-dmg \
		--volname "$(APP_NAME)" \
		--volicon Resources/AppIcon.icns \
		--background Resources/dmg_background.png \
		--window-pos 200 120 \
		--window-size 660 400 \
		--icon-size 128 \
		--icon "$(DMG_APP)" 180 170 \
		--hide-extension "$(DMG_APP)" \
		--app-drop-link 480 170 \
		$(DMG_NAME) \
		.dmg-stage/
	rm -rf .dmg-stage
	@echo "Created $(DMG_NAME)"

install: bundle
	mkdir -p $(INSTALL_DIR)
	rm -rf "$(INSTALL_DIR)/$(APP_BUNDLE)"
	cp -R $(APP_BUNDLE) "$(INSTALL_DIR)/"
	@echo "Installed to $(INSTALL_DIR)/$(APP_BUNDLE)"

clean:
	swift package clean
	rm -rf $(APP_BUNDLE) $(DMG_NAME) .dmg-stage
