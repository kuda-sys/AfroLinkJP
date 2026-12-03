@echo off
cd /d "%~dp0"
where py >nul 2>&1
if errorlevel 1 goto no_python
start "AfroLinkJP local server" cmd /k "py -m http.server 5500 --bind 127.0.0.1"
timeout /t 2 /nobreak >nul
start "" "http://localhost:5500/"
exit /b
:no_python
echo Python is not installed or the py launcher is not available.
echo Install Python from https://www.python.org/downloads/ and try again.
pause
