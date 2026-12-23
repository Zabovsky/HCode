@echo off
setlocal
cd /d "%~dp0"

where pwsh >nul 2>nul
if errorlevel 1 (
  echo PowerShell 7 ^(pwsh^) not found. Install it from https://aka.ms/powershell
  pause
  exit /b 1
)

echo Clearing HCode cache on the connected tablet.
echo.

pwsh -NoProfile -File "%~dp0harmony\scripts\clear-cache.ps1" %*
set "ERR=%ERRORLEVEL%"
echo.
if not "%ERR%"=="0" (
  echo Cache clear failed with code %ERR%.
) else (
  echo Cache cleared. HCode was relaunched.
)
pause
exit /b %ERR%
