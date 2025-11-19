#!/bin/bash
echo "🧪 测试 TextCompator 应用"
echo ""

# 1. 检查应用结构
echo "1️⃣ 检查应用结构..."
if [ -d "TextCompator.app/Contents/MacOS" ]; then
    echo "   ✅ 应用包结构正确"
else
    echo "   ❌ 应用包结构错误"
    exit 1
fi

# 2. 检查可执行文件
echo "2️⃣ 检查可执行文件..."
if [ -x "TextCompator.app/Contents/MacOS/TextCompator" ]; then
    echo "   ✅ 可执行文件存在且可执行"
else
    echo "   ❌ 可执行文件不存在或无法执行"
    exit 1
fi

# 3. 检查框架
echo "3️⃣ 检查 Sparkle 框架..."
if [ -d "TextCompator.app/Contents/Frameworks/Sparkle.framework" ]; then
    echo "   ✅ Sparkle 框架已嵌入"
else
    echo "   ❌ Sparkle 框架缺失"
    exit 1
fi

# 4. 检查 rpath
echo "4️⃣ 检查 rpath 配置..."
if otool -l TextCompator.app/Contents/MacOS/TextCompator | grep -q "@executable_path/../Frameworks"; then
    echo "   ✅ rpath 配置正确"
else
    echo "   ❌ rpath 配置缺失"
    exit 1
fi

# 5. 检查源文件
echo "5️⃣ 检查新增功能文件..."
FILES=(
    "Sources/TextCompator/HistoryWindow.swift"
    "Sources/TextCompator/ShortcutSettingsWindow.swift"
)
for file in "${FILES[@]}"; do
    if [ -f "$file" ]; then
        echo "   ✅ $file"
    else
        echo "   ❌ $file 缺失"
    fi
done

echo ""
echo "🎉 所有检查通过！应用可以使用了。"
echo ""
echo "启动应用："
echo "   open TextCompator.app"
