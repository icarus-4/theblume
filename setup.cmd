@echo off
rem Double-click to set up the Ivies website project on a new Windows PC.
rem It runs scripts\setup.ps1; see that file or docs\HANDOFF.md for details.
powershell.exe -NoProfile -ExecutionPolicy Bypass -File "%~dp0scripts\setup.ps1" %*
echo.
pause
