@echo off
REM ============================================================
REM  run_sim.bat  —  compile and simulate both FSM testbenches
REM  Requires: iverilog + vvp in PATH (or C:\iverilog\bin)
REM ============================================================

SET IVERILOG=C:\iverilog\bin\iverilog.exe
SET VVP=C:\iverilog\bin\vvp.exe

REM Detect if iverilog is already in PATH
WHERE iverilog >nul 2>&1
IF %ERRORLEVEL% == 0 (
    SET IVERILOG=iverilog
    SET VVP=vvp
)

echo.
echo ============================================
echo   Compiling Moore FSM testbench...
echo ============================================
%IVERILOG% -o sim\tb_moore.vvp rtl\seq_detector_moore.v tb\tb_moore.v
IF %ERRORLEVEL% NEQ 0 ( echo [ERROR] Moore compilation failed. & exit /b 1 )
echo [OK] Compiled to sim\tb_moore.vvp

echo.
echo ============================================
echo   Running Moore simulation...
echo ============================================
%VVP% sim\tb_moore.vvp
IF %ERRORLEVEL% NEQ 0 ( echo [ERROR] Moore simulation failed. & exit /b 1 )

echo.
echo ============================================
echo   Compiling Mealy FSM testbench...
echo ============================================
%IVERILOG% -o sim\tb_mealy.vvp rtl\seq_detector_mealy.v tb\tb_mealy.v
IF %ERRORLEVEL% NEQ 0 ( echo [ERROR] Mealy compilation failed. & exit /b 1 )
echo [OK] Compiled to sim\tb_mealy.vvp

echo.
echo ============================================
echo   Running Mealy simulation...
echo ============================================
%VVP% sim\tb_mealy.vvp
IF %ERRORLEVEL% NEQ 0 ( echo [ERROR] Mealy simulation failed. & exit /b 1 )

echo.
echo ============================================
echo   All simulations complete!
echo   VCD waveforms generated in sim\:
echo     moore.vcd  -  open with: gtkwave sim\moore.vcd sim\moore.gtkw
echo     mealy.vcd  -  open with: gtkwave sim\mealy.vcd sim\mealy.gtkw
echo ============================================
