@echo off
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0deploy_cloud.ps1" %*
exit /b %ERRORLEVEL%
