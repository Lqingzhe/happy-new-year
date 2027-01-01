@echo off
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0sync-text.ps1"
if errorlevel 1 (
  echo.
  echo Sync failed. Check docs files and headings.
) else (
  echo.
  echo Synced. Open happynewyearDoubao.html to check.
)
pause
