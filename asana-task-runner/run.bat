@echo off
powershell -ExecutionPolicy RemoteSigned -File "%~dp0claude-asana-task-runner.ps1"
pause
