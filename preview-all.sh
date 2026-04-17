#!/usr/bin/env bash
# 本地预览：同时启动 Design System 与 Promuse Dashboard（后台常驻，关掉终端/Cursor 一般仍可访问）
# 用法：
#   ./preview-all.sh start    # 启动（默认）
#   ./preview-all.sh stop     # 停止
#   ./preview-all.sh status   # 查看端口是否在监听
#   ./preview-all.sh restart  # 先 stop 再 start
set -euo pipefail

ROOT="$(cd "$(dirname "$0")" && pwd)"
DS_DIR="$ROOT"
DB_DIR="$ROOT/promuse-dashboard"
PORT_DS="${PORT_DS:-3333}"
PORT_DB="${PORT_DB:-3334}"
LOG_DIR="${TMPDIR:-/tmp}/promuse-preview-logs"
mkdir -p "$LOG_DIR"

have_lsof() { command -v lsof >/dev/null 2>&1; }

pids_on_port() {
  local port="$1"
  if have_lsof; then
    lsof -tiTCP:"$port" -sTCP:LISTEN 2>/dev/null || true
  fi
}

stop_one() {
  local port="$1" label="$2"
  local pids
  pids="$(pids_on_port "$port")"
  if [[ -n "${pids//[$'\t\n\r ']/}" ]]; then
    # shellcheck disable=SC2086
    kill $pids 2>/dev/null || true
    sleep 0.25
    echo "已停止 ${label}（原端口 ${port}）"
  else
    echo "${label}：端口 ${port} 当前无监听"
  fi
}

cmd_stop() {
  stop_one "$PORT_DS" "Design System"
  stop_one "$PORT_DB" "Dashboard"
}

cmd_status() {
  for pair in "$PORT_DS:Design System" "$PORT_DB:Dashboard"; do
    port="${pair%%:*}"
    name="${pair#*:}"
    if have_lsof && lsof -iTCP:"$port" -sTCP:LISTEN -P >/dev/null 2>&1; then
      echo "OK  $name  http://localhost:${port}/"
    else
      echo "—   $name  端口 $port 未运行"
    fi
  done
}

start_one() {
  local dir="$1" port="$2" name="$3" log="$4"
  if [[ ! -d "$dir" ]]; then
    echo "错误：目录不存在 — $dir"
    exit 1
  fi
  if have_lsof && lsof -iTCP:"$port" -sTCP:LISTEN -P >/dev/null 2>&1; then
    echo "跳过 $name：端口 $port 已被占用（可先执行: $0 stop）"
    return 0
  fi
  (
    cd "$dir"
    nohup python3 -m http.server "$port" --bind 127.0.0.1 >>"$log" 2>&1 &
  )
  sleep 0.35
  if have_lsof && lsof -iTCP:"$port" -sTCP:LISTEN -P >/dev/null 2>&1; then
    echo "已启动 $name → http://localhost:${port}/"
  else
    echo "启动失败 $name，请查看日志: $log"
    exit 1
  fi
}

cmd_start() {
  if [[ ! -L "$DB_DIR" && ! -d "$DB_DIR" ]]; then
    echo "错误：找不到 Dashboard 路径（应为符号链接或目录）: $DB_DIR"
    exit 1
  fi
  start_one "$DS_DIR" "$PORT_DS" "Design System" "$LOG_DIR/design-system.log"
  start_one "$DB_DIR" "$PORT_DB" "Dashboard" "$LOG_DIR/dashboard.log"
  echo ""
  echo "常用链接："
  echo "  Design System  http://localhost:${PORT_DS}/index.html"
  echo "  DS 2.0 备份     http://localhost:${PORT_DS}/backups/index-v_design_system_2.0.html"
  echo "  Dashboard v1.7 http://localhost:${PORT_DB}/index-v1.7.html"
  echo ""
  echo "日志目录: $LOG_DIR"
  if [[ "$(uname -s)" == "Darwin" ]]; then
    open "http://localhost:${PORT_DS}/index.html" 2>/dev/null || true
  fi
}

ACTION="${1:-start}"
case "$ACTION" in
  start) cmd_start ;;
  stop) cmd_stop ;;
  status) cmd_status ;;
  restart)
    cmd_stop
    cmd_start
    ;;
  *)
    echo "用法: $0 [start|stop|status|restart]"
    exit 1
    ;;
esac
