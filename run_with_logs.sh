#!/bin/bash

echo "======================================"
echo "Text_Compator - 带日志启动"
echo "======================================"
echo ""
echo "提示："
echo "  - 快捷键默认为 ⌘⇧1 (第一次捕获) 和 ⌘⇧2 (第二次捕获)"
echo "  - 按 Ctrl+C 退出应用"
echo "  - 所有操作日志会显示在下方"
echo ""
echo "--------------------------------------"
echo "启动应用..."
echo "--------------------------------------"
echo ""

# 先关闭已运行的实例
killall TextCompator 2>/dev/null

# 运行应用
./TextCompator.app/Contents/MacOS/TextCompator
