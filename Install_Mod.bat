@echo off
chcp 65001 >nul
title Buckshot Roulette - 12 Players Mod Installer
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0patcher.ps1" -Action install
echo.
pause
