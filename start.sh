#!/usr/bin/env bash
# 朝词浅阅一键启动（Linux/macOS）：SQLite 本地模式，无需 MySQL
set -e
cd "$(dirname "$0")"
ROOT="$PWD"; BACKEND="$ROOT/backend"; FRONTEND="$ROOT/english-learning"
PY="$ROOT/venv/bin/python"

command -v python3 >/dev/null || { echo "[ERROR] 未找到 python3，请先安装 Python 3.11+"; exit 1; }
command -v npm >/dev/null || { echo "[ERROR] 未找到 npm，请先安装 Node 22+"; exit 1; }

[ -x "$PY" ] || { echo ".. 创建 venv"; python3 -m venv "$ROOT/venv"; }
if [ ! -f "$ROOT/venv/.deps-installed" ]; then
  echo ".. 安装后端依赖（首次）"
  "$PY" -m pip install -q --upgrade pip
  "$PY" -m pip install -q -r "$BACKEND/requirements.txt"
  touch "$ROOT/venv/.deps-installed"
fi
[ -d "$FRONTEND/node_modules" ] || { echo ".. 安装前端依赖（首次）"; (cd "$FRONTEND" && npm install); }

if [ ! -f "$BACKEND/.env" ]; then
  echo ".. 生成 backend/.env（SQLite 本地模式）"
  "$PY" -c "import secrets,pathlib; pathlib.Path(r'$BACKEND/.env').write_text('DATABASE_URL=sqlite:///data/chaoci.db\nSECRET_KEY='+secrets.token_hex(32)+'\nAPP_ENV=development\nLLM_API_KEY=\nLLM_BASE_URL=\nLLM_MODEL=\nLLM_PROVIDER_TYPE=custom\n', encoding='utf-8')"
fi

wait_http() { # port path tries
  for _ in $(seq 1 "$3"); do
    [ "$(curl -s -o /dev/null -w '%{http_code}' "http://localhost:$1$2" || true)" = "200" ] && { echo "OK  http://localhost:$1$2"; return; }
    sleep 1
  done
  echo "[WARN] 等待 $1 超时，请查看日志"
}

if curl -s -o /dev/null http://localhost:8001/health; then echo "OK  后端已运行";
else (cd "$BACKEND" && nohup "$PY" -m uvicorn app.main:app --host 127.0.0.1 --port 8001 >"$ROOT/backend.log" 2>&1 &); wait_http 8001 /health 90; fi

if curl -s -o /dev/null http://localhost:5174; then echo "OK  前端已运行";
else (cd "$FRONTEND" && nohup npm run dev >"$ROOT/frontend.log" 2>&1 &); wait_http 5174 "" 60; fi

echo "完成：http://localhost:5174 （注册新账号即可使用；日志 backend.log / frontend.log）"
[ "$1" = "nobrowser" ] || { command -v xdg-open >/dev/null && xdg-open http://localhost:5174 || open http://localhost:5174 || true; }
