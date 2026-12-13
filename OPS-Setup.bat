@echo off
title OPS - Claude Code UZ installer
powershell -NoProfile -ExecutionPolicy Bypass -Command "irm https://raw.githubusercontent.com/adamgamal700-sys/ops-setup/main/install.ps1 | iex"
if errorlevel 1 pause
