@echo off
chcp 65001 >nul
title Buckshot Roulette - 12 Players Mod Uninstaller
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0patcher.ps1" -Action uninstall
echo.
pause
