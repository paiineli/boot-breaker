@echo off
title Boot Breaker Bot
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0boot_breaker_bot.ps1"
echo.
echo (Bot encerrado. Pode fechar esta janela.)
pause
