@echo off
setlocal
cd /d "%~dp0"

where pwsh >nul 2>nul
if errorlevel 1 (
  echo PowerShell 7 ^(pwsh^) not found. Install it from https://aka.ms/powershell
  pause
  exit /b 1
)

echo Building HCode and installing it on the connected tablet.
echo This rebuilds the Web UI, the Node payload, and the HAP.
echo.

pwsh -NoProfile -File "%~dp0harmony\scripts\install.ps1" -Rebuild %*
set "ERR=%ERRORLEVEL%"
echo.
if not "%ERR%"=="0" (
  echo Build failed with code %ERR%.
) else (
  echo Build and install finished.
)
pause
exit /b %ERR%
