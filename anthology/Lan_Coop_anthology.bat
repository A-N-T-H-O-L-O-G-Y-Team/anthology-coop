@echo off
setlocal
powershell.exe -NoProfile -ExecutionPolicy Bypass -File "%~dp0xrRazom\Launch.ps1" %*
if errorlevel 1 pause
