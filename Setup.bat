@echo off
rem Double-click this file after cloning to set up the project (git config, Unity version check).
rem Pass -Check to only verify without changing anything.
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0Tools\Setup-Project.ps1" %*
pause
