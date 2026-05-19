#!/bin/bash

echo "📱 STARCom iOS 实时日志查看器"
echo "================================"
echo ""
echo "正在监听 STARCom 应用日志..."
echo "按 Ctrl+C 停止"
echo ""
echo "================================"
echo ""

# 实时查看 STARCom 应用的所有日志
xcrun simctl spawn booted log stream --predicate 'processImagePath contains "STARCom"' --style compact --color always
