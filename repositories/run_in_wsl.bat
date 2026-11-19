@echo off
REM ==============================================================================
REM Windows One-Click Launcher for Hardware Verification Suite via WSL
REM Survey: Hardware-Assisted Sensitive Data Protection in RISC-V Edge Processors
REM ==============================================================================

echo ======================================================================
echo   IEEE IoT-J Survey: Windows Launcher for WSL Hardware Simulations
echo ======================================================================

where wsl >nul 2>nul
if %ERRORLEVEL% neq 0 (
    echo [ERROR] Windows Subsystem for Linux (WSL) is not detected on your system.
    echo.
    echo To install WSL on Windows 10/11, open PowerShell as Administrator and run:
    echo     wsl --install
    echo.
    echo Then reboot your PC and re-run this script.
    pause
    exit /b 1
)

echo [INFO] WSL detected. Launching Linux verification environment...
echo [INFO] Executing master simulation runner: repositories/run_all_simulations.sh
echo.

wsl bash -c "cd \"$(wslpath '%~dp0')\" && ./run_all_simulations.sh"

echo.
echo ======================================================================
echo   Simulation Execution Finished. Press any key to exit.
echo ======================================================================
pause
