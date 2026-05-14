@echo off
REM EdgeClass AI — Backend Launcher
REM Run from the project root: start_backend.bat

echo ============================================
echo    EdgeClass AI — Backend Starting
echo ============================================
echo.
echo [1/3] Checking Ollama...
ollama list 2>nul
if %errorlevel% neq 0 (
    echo  WARNING: Ollama not running. Starting...
    start "" ollama serve
    timeout /t 3 /nobreak >nul
)

echo [2/3] Activating Python environment...
if exist backend\venv\Scripts\activate.bat (
    call backend\venv\Scripts\activate.bat
) else (
    echo  WARNING: No venv found. Using system Python.
)

echo [3/3] Starting FastAPI server...
cd backend
python main.py

pause
