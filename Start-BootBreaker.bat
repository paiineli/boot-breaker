@echo off
title Boot Breaker Bot
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0Start-BootBreaker.ps1"
echo.
echo (Bot encerrado. Pode fechar esta janela.)
pause
