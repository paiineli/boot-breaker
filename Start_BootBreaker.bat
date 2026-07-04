@echo off
title Boot Breaker Bot
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0boot_breaker_bot.ps1"
echo.
echo (Bot closed. You can close this window.)
pause
