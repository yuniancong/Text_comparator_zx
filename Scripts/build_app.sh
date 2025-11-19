#!/usr/bin/env bash
set -euo pipefail

ROOT=$(cd "$(dirname "$0")/.." && pwd)
cd "$ROOT"

echo "正在构建 TextCompator..."
/Applications/Xcode.app/Contents/Developer/Toolchains/XcodeDefault.xctoolchain/usr/bin/swift build -c release --arch arm64

APP="$ROOT/TextCompator.app"
rm -rf "$APP"
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources" "$APP/Contents/Frameworks"

echo "创建应用包..."

cat > "$APP/Contents/Info.plist" <<'PLIST'
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <key>CFBundleName</key><string>TextCompator</string>
    <key>CFBundleDisplayName</key><string>Text_Compator</string>
    <key>CFBundleIdentifier</key><string>com.textcompator.TextCompator</string>
    <key>CFBundleExecutable</key><string>TextCompator</string>
    <key>CFBundlePackageType</key><string>APPL</string>
    <key>CFBundleShortVersionString</key><string>1.0.0</string>
    <key>CFBundleVersion</key><string>1</string>
    <key>LSMinimumSystemVersion</key><string>14.0</string>
    <key>LSUIElement</key><true/>
    <key>NSHumanReadableCopyright</key><string>© 2025 TextCompator. Based on CodexBar by Peter Steinberger.</string>
    <key>NSAppleEventsUsageDescription</key><string>Text_Compator 需要辅助功能权限来捕获您选中的文本内容。</string>
</dict>
</plist>
PLIST

# 复制可执行文件
cp ".build/release/TextCompator" "$APP/Contents/MacOS/TextCompator"
chmod +x "$APP/Contents/MacOS/TextCompator"

# 嵌入 Sparkle.framework
if [[ -d ".build/release/Sparkle.framework" ]]; then
  echo "嵌入 Sparkle 框架..."
  cp -R ".build/release/Sparkle.framework" "$APP/Contents/Frameworks/"
  chmod -R a+rX "$APP/Contents/Frameworks/Sparkle.framework"

  # 添加 rpath 让应用能找到框架
  install_name_tool -add_rpath "@executable_path/../Frameworks" "$APP/Contents/MacOS/TextCompator" 2>/dev/null || true
fi

# 清理扩展属性
xattr -cr "$APP" 2>/dev/null || true
find "$APP" -name '._*' -delete 2>/dev/null || true

echo "✅ 创建成功: $APP"
echo ""
echo "运行方式："
echo "  open $APP"
echo ""
echo "或者双击 TextCompator.app 启动"
