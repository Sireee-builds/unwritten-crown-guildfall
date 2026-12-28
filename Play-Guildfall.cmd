@echo off
setlocal
cd /d "%~dp0"
if not exist "web\index.pck" (
  node build-web.cjs
  if errorlevel 1 (
    echo See README.md for Godot and Web template setup.
    pause
    exit /b 1
  )
)
start "Guildfall" /min node serve.cjs
timeout /t 1 /nobreak >nul
start "" "http://127.0.0.1:8429/"
