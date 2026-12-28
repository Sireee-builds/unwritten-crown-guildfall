@echo off
setlocal
cd /d "%~dp0.."
node run-tests.cjs
set "result=%errorlevel%"
pause
exit /b %result%
