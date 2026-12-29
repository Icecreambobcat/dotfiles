APP := bin/WiFiSSID.app
BIN := $(APP)/Contents/MacOS/WiFiSSID
REASON := Show the connected Wi-Fi network name in SketchyBar. No coordinates are requested.

$(BIN): main.swift Makefile
	mkdir -p $(APP)/Contents/MacOS
	printf '%s\n' '<plist version="1.0"><dict>' \
		'<key>CFBundleIdentifier</key><string>local.sketchybar.WiFiSSID</string>' \
		'<key>CFBundleName</key><string>SketchyBar WiFi</string>' \
		'<key>CFBundleExecutable</key><string>WiFiSSID</string>' \
		'<key>CFBundlePackageType</key><string>APPL</string>' \
		'<key>CFBundleVersion</key><string>1</string>' \
		'<key>LSUIElement</key><true/>' \
		'<key>NSLocationUsageDescription</key><string>$(REASON)</string>' \
		'<key>NSLocationWhenInUseUsageDescription</key><string>$(REASON)</string>' \
		'</dict></plist>' > $(APP)/Contents/Info.plist
	swiftc -O main.swift -o $(BIN)
	codesign --force --sign - $(APP)
