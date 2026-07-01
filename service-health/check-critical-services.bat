@echo off
::
:: service-health\check-critical-services.bat
::
:: PURPOSE
::   Checks a configurable list of critical Windows services, logs
::   their state, and attempts one restart for any that are stopped.
::   Designed to run as a scheduled task or from a monitoring RMM
::   agent on legacy servers where a full PowerShell watchdog script
::   isn't deployable.
::
:: CONFIGURATION
::   Edit the SERVICES variable below. Space-separated service names
::   (the "Service Name" column in services.msc, not the Display Name).
::
:: WHY NOT SC QUERY IN A LOOP
::   sc query returns a multi-line block per service, which is harder
::   to parse in batch than just checking the exit code of
::   'sc query <name>' combined with findstr on the STATE line.

@echo off
setlocal EnableDelayedExpansion

set SERVICES=wuauserv Winmgmt EventLog W32Time
set LOG_PATH=%TEMP%\service-health-%COMPUTERNAME%.log
set RESTART_ATTEMPTS=0
set RESTART_FAILURES=0

echo [%DATE% %TIME%] Service health check on %COMPUTERNAME% >> "%LOG_PATH%"

for %%s in (%SERVICES%) do (
    sc query "%%s" 2>nul | findstr /i "RUNNING" >nul
    if !errorlevel! equ 0 (
        echo [%DATE% %TIME%] OK      %%s >> "%LOG_PATH%"
    ) else (
        :: Double-check it's actually stopped and not in a transitional
        :: state (START_PENDING, STOP_PENDING) — restarting a service
        :: mid-transition can make things worse, not better.
        sc query "%%s" 2>nul | findstr /i "PENDING" >nul
        if !errorlevel! equ 0 (
            echo [%DATE% %TIME%] PENDING %%s -- skipping restart, service is in transition >> "%LOG_PATH%"
        ) else (
            echo [%DATE% %TIME%] STOPPED %%s -- attempting restart >> "%LOG_PATH%"
            set /a RESTART_ATTEMPTS+=1
            sc start "%%s" >nul 2>&1
            timeout /t 5 /nobreak >nul
            sc query "%%s" 2>nul | findstr /i "RUNNING" >nul
            if !errorlevel! equ 0 (
                echo [%DATE% %TIME%] RECOVERED %%s restarted successfully >> "%LOG_PATH%"
            ) else (
                echo [%DATE% %TIME%] FAILED    %%s could not be restarted >> "%LOG_PATH%"
                set /a RESTART_FAILURES+=1
            )
        )
    )
)

echo [%DATE% %TIME%] Summary: %RESTART_ATTEMPTS% restart(s) attempted, %RESTART_FAILURES% failure(s) >> "%LOG_PATH%"
echo Service health check complete. Log: %LOG_PATH%

if %RESTART_FAILURES% gtr 0 exit /b 1
endlocal
goto :eof
