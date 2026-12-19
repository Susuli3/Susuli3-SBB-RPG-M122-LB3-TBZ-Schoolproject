@echo off
where pwsh.exe >nul 2>nul
if errorlevel 1 (
  echo PowerShell 7.6 LTS is required. Install it from https://aka.ms/powershell
  pause
  exit /b 1
)
pwsh.exe -NoProfile -File "%~dp0SBB-JRPG-Main.ps1" %*
if errorlevel 1 (
  echo Game ended with an error.
  pause
  exit /b 1
)
