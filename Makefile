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
	@if [ "$(VERSION)" != "dev" ]; then \
		/usr/libexec/PlistBuddy -c "Set :CFBundleShortVersionString $(VERSION)" $(APP_BUNDLE)/Contents/Info.plist; \
	fi

dmg: bundle
	rm -f $(DMG_NAME)
	hdiutil create -volname "$(APP_NAME)" \
		-srcfolder $(APP_BUNDLE) \
		-ov -format UDZO \
		$(DMG_NAME)
	@echo "Created $(DMG_NAME)"

install: bundle
	mkdir -p $(INSTALL_DIR)
	rm -rf "$(INSTALL_DIR)/$(APP_BUNDLE)"
	cp -R $(APP_BUNDLE) "$(INSTALL_DIR)/"
	@echo "Installed to $(INSTALL_DIR)/$(APP_BUNDLE)"

clean:
	swift package clean
	rm -rf $(APP_BUNDLE) $(DMG_NAME)
