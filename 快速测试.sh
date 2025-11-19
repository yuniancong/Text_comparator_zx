#!/bin/bash

echo "======================================"
echo "Text_Compator 快速测试"
echo "======================================"
echo ""

# 检查应用是否存在
if [[ ! -d "TextCompator.app" ]]; then
    echo "❌ TextCompator.app 不存在"
    echo "请先运行: bash Scripts/build_app.sh"
    exit 1
fi

echo "✅ 应用存在"
echo ""
echo "系统信息："
sw_vers
echo ""

echo "--------------------------------------"
echo "测试步骤："
echo "--------------------------------------"
echo "1. 应用将在终端中启动并显示日志"
echo "2. 启动后请观察日志，确认快捷键注册成功"
echo "3. 在任意应用中选中一些文本"
echo "4. 按下 ⌘⇧1 (Cmd+Shift+1)"
echo "5. 观察日志输出，确认快捷键被触发"
echo "6. 再选中另一段文本"
echo "7. 按下 ⌘⇧2 (Cmd+Shift+2)"
echo "8. 应该会弹出比较窗口"
echo ""
echo "按 Enter 继续..."
read

# 运行应用
./run_with_logs.sh
