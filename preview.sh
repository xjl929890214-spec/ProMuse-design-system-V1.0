#!/bin/bash
# 在 macOS「终端」(Terminal.app) 中运行：双击不可执行时请打开终端拖入本文件回车。
# Cursor 内置环境里起的 http.server，有时系统浏览器访问不到，请用本脚本在本机启动。
# 需要同时常驻 Design System + Dashboard：同目录执行 ./preview-all.sh start（后台 nohup，更不易断）。
set -euo pipefail
cd "$(dirname "$0")"
PORT="${1:-8765}"
if lsof -iTCP:"$PORT" -sTCP:LISTEN >/dev/null 2>&1; then
  echo "端口 $PORT 已被占用，可改用: $0 8888"
  exit 1
fi
python3 -m http.server "$PORT" --bind 127.0.0.1 &
sleep 0.4
open "http://127.0.0.1:$PORT/"
echo "已尝试打开浏览器。服务 PID $! — 在本窗口按 Ctrl+C 可停止。"
wait
