#!/bin/zsh
# 将 SnowTale.app 编译打包到 ~/Applications（或 $1 指定的目录）。
# 默认构建 macOS 13.0+ Apple Silicon + Intel 通用二进制；
# 可通过环境变量 MIN_MACOS / ARCHS 指定最低系统与架构，例如：
#   MIN_MACOS=26.0 ARCHS=arm64 zsh make-app.sh
# 双击 SnowTale.app 就开始下雪；菜单栏 ❄︎ 图标可打开控制面板。
set -euo pipefail
cd "$(dirname "$0")"

DEST="${1:-$HOME/Applications}"
MIN_MACOS="${MIN_MACOS:-13.0}"
ARCHS="${ARCHS:-arm64 x86_64}"
APP="$DEST/SnowTale.app"

rm -rf "$APP"
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources/Music"

arch_bins=()
for arch in ${=ARCHS}; do
    out="$APP/Contents/MacOS/WinterIsComing_$arch"
    swiftc -O -target "${arch}-apple-macos${MIN_MACOS}" -Xlinker -dead_strip Sources/*.swift -o "$out"
    arch_bins+=("$out")
done
if [ ${#arch_bins[@]} -gt 1 ]; then
    lipo -create -output "$APP/Contents/MacOS/WinterIsComing" "${arch_bins[@]}"
else
    mv "${arch_bins[1]}" "$APP/Contents/MacOS/WinterIsComing"
fi
for b in "${arch_bins[@]}"; do rm -f "$b"; done
strip -x "$APP/Contents/MacOS/WinterIsComing"

if [ -d "assets/music" ]; then
    cp -f assets/music/*.mp3 "$APP/Contents/Resources/Music/"
fi
if [ -f "assets/AppIcon.icns" ]; then
    cp -f "assets/AppIcon.icns" "$APP/Contents/Resources/AppIcon.icns"
fi
if [ -f "assets/screensaver_bg.jpg" ]; then
    cp -f "assets/screensaver_bg.jpg" "$APP/Contents/Resources/screensaver_bg.jpg"
fi

cat > "$APP/Contents/Info.plist" <<PLIST
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
	<key>CFBundleName</key>
	<string>SnowTale</string>
	<key>CFBundleDisplayName</key>
	<string>SnowTale</string>
	<key>CFBundleExecutable</key>
	<string>WinterIsComing</string>
	<key>CFBundleIdentifier</key>
	<string>com.snowtale.desktop</string>
	<key>CFBundleIconFile</key>
	<string>AppIcon</string>
	<key>CFBundleShortVersionString</key>
	<string>1.6.0</string>
	<key>CFBundleVersion</key>
	<string>1.6.0</string>
	<key>CFBundleDevelopmentRegion</key>
	<string>zh_CN</string>
	<key>CFBundleLocalizations</key>
	<array>
		<string>zh_CN</string>
	</array>
	<key>CFBundlePackageType</key>
	<string>APPL</string>
	<key>LSMinimumSystemVersion</key>
	<string>${MIN_MACOS}</string>
	<key>LSUIElement</key>
	<true/>
	<key>NSHighResolutionCapable</key>
	<true/>
</dict>
</plist>
PLIST

xattr -cr "$APP" >/dev/null 2>&1 || true
codesign --force --deep --sign - --identifier "com.snowtale.desktop" "$APP" >/dev/null 2>&1 || true

if [ ${#arch_bins[@]} -gt 1 ]; then
    ARCH_DESC="通用二进制"
else
    ARCH_DESC="$ARCHS"
fi
echo "❄︎ 已生成安装包（macOS ${MIN_MACOS}+ · ${ARCH_DESC}）：$APP"
echo "   双击它（或运行 open \"$APP\"）就可以下雪了。"
