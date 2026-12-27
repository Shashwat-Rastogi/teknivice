@echo off
rem Installe Pose ta teuf : prepare Python a cote du projet, puis pose les questions.
chcp 65001 >nul
cd /d "%~dp0"
if not exist .venv py -3 -m venv .venv
if errorlevel 1 (
    echo Il faut Python 3.11 ou plus recent : https://www.python.org/downloads/
    pause
    exit /b 1
)
.venv\Scripts\python -m pip install --quiet -r requirements.txt
.venv\Scripts\python teuf.py %*
pause
