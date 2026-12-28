@echo off
setlocal
cd /d "%~dp0"

echo Launching CS Admin Brand Manager & Release Studio GUI...
python app_config\gui.py %*
if errorlevel 1 (
    py app_config\gui.py %*
)
