@echo off
setlocal enabledelayedexpansion
title ChaoCiQianYue - One-Click Start
cd /d "%~dp0"

set "ROOT=%~dp0"
set "BACKEND=%ROOT%backend"
set "FRONTEND=%ROOT%english-learning"
set "VENV=%ROOT%venv"
set "PY=%VENV%\Scripts\python.exe"

echo.
echo  ==============================================
echo   ChaoCiQianYue - One-Click Start (SQLite local)
echo  ==============================================
echo.

REM ---------- 1. Python + venv + deps ----------
echo [1/5] Checking Python ...
set "SYS_PY="
where py >nul 2>&1 && set "SYS_PY=py -3"
if not defined SYS_PY (
  where python >nul 2>&1 && set "SYS_PY=python"
)
if not defined SYS_PY (
  echo   [ERROR] Python not found. Install Python 3.11+ from https://www.python.org/downloads/
  echo           Tick "Add python.exe to PATH" during setup, then re-run this script.
  pause
  exit /b 1
)
if not exist "%PY%" (
  echo   ..  Creating venv ...
  %SYS_PY% -m venv "%VENV%"
  if errorlevel 1 (
    echo   [ERROR] Failed to create venv. Check your Python installation.
    pause
    exit /b 1
  )
)
if not exist "%VENV%\.deps-installed" (
  echo   ..  Installing backend dependencies (first run only, may take a few minutes) ...
  "%PY%" -m pip install --upgrade pip -q
  "%PY%" -m pip install -r "%BACKEND%\requirements.txt" -q
  if errorlevel 1 (
    echo   [ERROR] pip install failed. Check network, then re-run.
    pause
    exit /b 1
  )
  echo done> "%VENV%\.deps-installed"
)
echo   OK   Python ready

REM ---------- 2. Node + frontend deps ----------
echo [2/5] Checking Node.js ...
where npm >nul 2>&1
if errorlevel 1 (
  echo   [ERROR] Node.js / npm not found. Install Node 22+ from https://nodejs.org/
  pause
  exit /b 1
)
if not exist "%FRONTEND%\node_modules" (
  echo   ..  Installing frontend dependencies (first run only) ...
  pushd "%FRONTEND%"
  call npm install
  if errorlevel 1 (
    popd
    echo   [ERROR] npm install failed. Check network, then re-run.
    pause
    exit /b 1
  )
  popd
)
echo   OK   Node ready

REM ---------- 3. backend .env (SQLite local mode) ----------
echo [3/5] Checking backend config ...
if not exist "%BACKEND%\.env" (
  echo   ..  Generating backend\.env (SQLite local mode, no MySQL needed) ...
  "%PY%" -c "import secrets,pathlib; p=pathlib.Path(r'%BACKEND%\.env'); p.write_text('DATABASE_URL=sqlite:///data/chaoci.db\nSECRET_KEY='+secrets.token_hex(32)+'\nAPP_ENV=development\nLLM_API_KEY=\nLLM_BASE_URL=\nLLM_MODEL=\nLLM_PROVIDER_TYPE=custom\n', encoding='utf-8')"
  if errorlevel 1 (
    echo   [ERROR] Failed to write backend\.env
    pause
    exit /b 1
  )
  echo   OK   backend\.env created. To use MySQL instead, edit it per .env.example
) else (
  echo   OK   backend\.env exists (kept as-is)
)

REM ---------- 4. Backend ----------
echo [4/5] Checking backend API (8001) ...
netstat -ano 2>nul | findstr /C:":8001 " | findstr "LISTENING" >nul
if errorlevel 1 (
  echo   ..  Starting FastAPI backend ...
  start "backend-8001" /min cmd /c "cd /d %BACKEND% && %PY% -m uvicorn app.main:app --host 127.0.0.1 --port 8001"
  call :wait_http 8001 /health 90
) else (
  echo   OK   Backend already running
)

REM ---------- 5. Frontend + browser ----------
echo [5/5] Checking frontend (5174) ...
netstat -ano 2>nul | findstr /C:":5174 " | findstr "LISTENING" >nul
if errorlevel 1 (
  echo   ..  Starting Vite frontend ...
  start "frontend-5174" /min cmd /c "cd /d %FRONTEND% && npm run dev"
  call :wait_http 5174 "" 60
) else (
  echo   OK   Frontend already running
)

if /i not "%~1"=="nobrowser" (
  start "" http://localhost:5174
)

echo.
echo  ==============================================
echo   All done. Register a new account to start.
echo     Frontend : http://localhost:5174
echo     API docs : http://localhost:8001/docs
echo  ==============================================
echo.
echo   Services run in minimized windows; close them to stop.
pause
exit /b

REM ---------- Subroutine: poll until HTTP ready ----------
:wait_http
set "port=%~1"
set "wpath=%~2"
set "max=%~3"
set /a tries=0
:wait_loop
set /a tries+=1
set "code="
for /f %%c in ('curl -s -o nul -w "%%{http_code}" http://localhost:%port%%wpath% 2^>nul') do set "code=%%c"
if "!code!"=="200" (
  echo   OK   http://localhost:%port%%wpath% is ready
  goto :eof
)
if !tries! geq !max! (
  echo   [WARN] Timeout waiting for port %port%. Open the minimized service window to see the error log.
  goto :eof
)
>nul ping -n 2 127.0.0.1
goto wait_loop
