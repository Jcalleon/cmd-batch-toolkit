@echo off
::
:: scheduled-tasks\create-scheduled-task.bat
::
:: PURPOSE
::   Template for creating a scheduled task via schtasks with security-
::   appropriate settings — running as a dedicated service account
::   rather than SYSTEM, with the RunLevel set to LimitedToken (not
::   highest privileges) unless explicitly required.
::
:: USAGE
::   Edit the variables in the :config section, then run this script
::   once from an elevated command prompt to register the task.
::   Remove this script from the machine after the task is created —
::   it shouldn't live as a persistent file since it may contain a
::   service account name.
::
:: SECURITY NOTE
::   DO NOT hardcode a password in this script. Either:
::   a) Use a Group Managed Service Account (gMSA), which doesn't
::      need a password in scheduled tasks — /RU "DOMAIN\svc-account$"
::      with no /RP (gMSA passwords are managed automatically by AD)
::   b) Pass the password as a CLI argument when running this setup
::      script, or enter it interactively when schtasks prompts.

@echo off
setlocal

:: ---- Configuration (edit these) ----
set TASK_NAME=MyApp-DailyReport
set TASK_DESCRIPTION=Daily report generation for MyApp
set SCRIPT_PATH=C:\Scripts\generate-daily-report.bat
set RUN_AS_ACCOUNT=DOMAIN\svc-myapp
:: Leave RUN_AS_PASSWORD blank to be prompted interactively (preferred)
:: or pass as %1 from a wrapper that reads from a credential store.
set RUN_AS_PASSWORD=%~1

:: Schedule: daily at 2:00 AM
set SCHEDULE_TYPE=DAILY
set SCHEDULE_TIME=02:00

:: ---- Create the task ----
echo Creating scheduled task: %TASK_NAME%

if "%RUN_AS_PASSWORD%"=="" (
    :: Prompt interactively — schtasks will ask for the password when
    :: the /RP flag is omitted for a non-SYSTEM, non-gMSA account.
    schtasks /create ^
        /tn "%TASK_NAME%" ^
        /tr "%SCRIPT_PATH%" ^
        /sc %SCHEDULE_TYPE% ^
        /st %SCHEDULE_TIME% ^
        /ru "%RUN_AS_ACCOUNT%" ^
        /rl LIMITED ^
        /f
) else (
    schtasks /create ^
        /tn "%TASK_NAME%" ^
        /tr "%SCRIPT_PATH%" ^
        /sc %SCHEDULE_TYPE% ^
        /st %SCHEDULE_TIME% ^
        /ru "%RUN_AS_ACCOUNT%" ^
        /rp "%RUN_AS_PASSWORD%" ^
        /rl LIMITED ^
        /f
    :: Clear the variable immediately after use
    set RUN_AS_PASSWORD=
)

if errorlevel 1 (
    echo [ERROR] Failed to create scheduled task.
    exit /b 1
)

echo Scheduled task '%TASK_NAME%' created successfully.
echo Verify with: schtasks /query /tn "%TASK_NAME%" /fo LIST /v

endlocal
goto :eof
