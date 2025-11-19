#!/bin/bash
echo "=== Text_Compator 应用验证 ==="
echo ""

# 检查应用是否存在
if [[ ! -d "TextCompator.app" ]]; then
    echo "❌ TextCompator.app 不存在"
    exit 1
fi

echo "✅ TextCompator.app 存在"

# 检查可执行文件
if [[ ! -f "TextCompator.app/Contents/MacOS/TextCompator" ]]; then
    echo "❌ 可执行文件不存在"
    exit 1
fi

echo "✅ 可执行文件存在"

# 检查 Info.plist
if [[ ! -f "TextCompator.app/Contents/Info.plist" ]]; then
    echo "❌ Info.plist 不存在"
    exit 1
fi

echo "✅ Info.plist 存在"

# 检查辅助功能权限说明
if grep -q "NSAppleEventsUsageDescription" "TextCompator.app/Contents/Info.plist"; then
    echo "✅ 辅助功能权限说明已添加"
else
    echo "❌ 缺少辅助功能权限说明"
    exit 1
fi

# 检查 Sparkle 框架
if [[ -d "TextCompator.app/Contents/Frameworks/Sparkle.framework" ]]; then
    echo "✅ Sparkle 框架已嵌入"
else
    echo "⚠️  Sparkle 框架未嵌入"
fi

echo ""
echo "=== 验证完成 ==="
echo ""
echo "可以运行以下命令启动应用："
echo "  open TextCompator.app"
echo ""
echo "首次运行注意事项："
echo "1. 应用会提示授予辅助功能权限"
echo "2. 在系统设置中授予权限后重启应用"
echo "3. 默认快捷键："
echo "   - 第一次捕获：⌘⇧1"
echo "   - 第二次捕获：⌘⇧2"
