@echo off
setlocal
cd /d "%~dp0"
where py >nul 2>nul
if errorlevel 1 (
  echo Python 3 was not found. Install Python 3.10 or newer from python.org and try again.
  pause
  exit /b 1
)
py bully_modern_launcher.py
