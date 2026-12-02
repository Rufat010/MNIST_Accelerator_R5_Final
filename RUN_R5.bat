@echo off
setlocal
cd /d "%~dp0"
set "ROOT=%CD%"
set "MODE=fast"
if /I "%~1"=="full" set "MODE=full"
where xvhdl >nul 2>&1
if errorlevel 1 (
    echo ERROR: Open Vivado 2023.2 Command Prompt first, or run settings64.bat.
    exit /b 1
)
set "RUN=%ROOT%\r5_run_%MODE%"
if not exist "%RUN%\run" mkdir "%RUN%\run"
xcopy "%ROOT%\sources_1\imports\*" "%RUN%\imports\" /E /I /Y >nul
if errorlevel 1 goto :failed
cd /d "%RUN%\run"
set "SRC=%ROOT%\sources_1\new"
set "SIM=%ROOT%\sim_1\r5"
set "DB=%SIM%\db_fsm_fast.vhd"
set "ELAB_ARGS="
if /I "%MODE%"=="full" (
    set "DB=%SRC%\db_fsm.vhd"
    set "ELAB_ARGS=-generic_top DEBOUNCE_CLOCK_ITERATIONS=4000000"
)
echo Running R5 mode: %MODE%
if exist r5_xsim.log del r5_xsim.log
call xvhdl -2008 "%SIM%\r5_golden_pkg.vhd" "%DB%" "%SRC%\rising_edge_detector.vhd" "%SRC%\processing_elements.vhd" "%SRC%\relu.vhd" "%SRC%\ram.vhd" "%SRC%\arg_max.vhd" "%SRC%\rom.vhd" "%SRC%\rom_sp.vhd" "%SRC%\inference_handler.vhd" "%SIM%\top_r5_sim.vhd" "%ROOT%\sim_1\new\top_tb.vhd"
if errorlevel 1 goto :failed
call xelab work.top_tb -s r5_snapshot %ELAB_ARGS%
if errorlevel 1 goto :failed
call xsim r5_snapshot -runall -log r5_xsim.log
if errorlevel 1 goto :failed
findstr /C:"R5 PASS: image 0 hidden values 64/64 and logits 10/10" r5_xsim.log >nul
if errorlevel 1 goto :failed
findstr /C:"R5 PASS: 16/16 golden predictions" r5_xsim.log >nul
if errorlevel 1 goto :failed
findstr /C:"R5 FAIL:" r5_xsim.log >nul
if not errorlevel 1 goto :failed
echo.
echo R5 ALL CHECKS PASSED. See "%RUN%\run\r5_xsim.log"
exit /b 0
:failed
echo.
echo R5 RUN FAILED OR INCOMPLETE. Review the simulator output and logs in "%RUN%\run".
exit /b 1
