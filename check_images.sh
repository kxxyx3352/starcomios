#!/bin/bash

echo "检查按钮图片..."
echo ""

for img in btn_show_run btn_reset btn_save btn_reboot btn_send_gps btn_sfp_power; do
    path="STARCom/Assets.xcassets/${img}.imageset/${img}.png"
    if [ -f "$path" ]; then
        echo "✓ $img.png 存在"
        file "$path"
        # 检查图片是否是灰度图
        sips -g pixelWidth -g pixelHeight -g hasAlpha -g space "$path" 2>/dev/null | grep -E "pixelWidth|pixelHeight|hasAlpha|space"
        echo ""
    else
        echo "✗ $img.png 不存在"
        echo ""
    fi
done
