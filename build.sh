#!/bin/zsh
# Builds "Christmas Mac.app" next to this file. Needs Apple's Command Line Tools (xcode-select --install).
set -e; cd "${0:a:h}"; A="Christmas Mac.app"; rm -rf "$A"; mkdir -p "$A/Contents/MacOS"
swiftc -O -swift-version 5 Art.swift Scene.swift main.swift -o "$A/Contents/MacOS/ChristmasMac"
cat > "$A/Contents/Info.plist" <<P
<?xml version="1.0" encoding="UTF-8"?><!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd"><plist version="1.0"><dict>
<key>CFBundleExecutable</key><string>ChristmasMac</string><key>CFBundleIdentifier</key><string>local.christmas-mac</string><key>CFBundleName</key><string>Christmas Mac</string><key>CFBundlePackageType</key><string>APPL</string>
<key>CFBundleShortVersionString</key><string>1.0</string><key>LSMinimumSystemVersion</key><string>13.0</string><key>LSUIElement</key><true/><key>NSHighResolutionCapable</key><true/></dict></plist>
P
codesign --force -s - "$A"; echo built
