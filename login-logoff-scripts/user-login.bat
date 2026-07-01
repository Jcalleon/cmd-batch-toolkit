@echo off
::
:: login-logoff-scripts\user-login.bat
::
:: PURPOSE
::   GPO user login script — maps department network drives, sets
::   common environment variables, and logs the login event to a
::   central share. Designed to be deployed via Group Policy:
::   User Configuration > Windows Settings > Scripts > Logon.
::
:: WHY BATCH, NOT POWERSHELL
::   PowerShell execution policy is commonly set to Restricted on user
::   workstations as a security control. A logon script that requires
::   PowerShell either needs an Unrestricted policy (bad for security)
::   or a -ExecutionPolicy Bypass flag (which can itself be blocked by
::   WDAC/AppLocker on hardened builds). Batch doesn't have an
::   execution policy — it's always available on any Windows version.
::
:: CUSTOMIZATION
::   Set the variables in the :config section below. Everything else
::   reads from those values, so adapting this to a different environment
::   is a config-section-only change, not a hunt through the script body.

setlocal EnableDelayedExpansion

:: ---- Configuration ----
set LOG_SHARE=\\fileserver\IT-Logs\login-events
set DEPT_MAP_ROOT=\\fileserver\Departments
set COMMON_DRIVE=Z:
set COMMON_SHARE=\\fileserver\Common
set TIMESTAMP=%DATE:~10,4%-%DATE:~4,2%-%DATE:~7,2%_%TIME:~0,2%-%TIME:~3,2%-%TIME:~6,2%
:: Replace spaces in timestamp (single-digit hours render as " 9:00")
set TIMESTAMP=%TIMESTAMP: =0%

:: ---- Log the login event ----
if not exist "%LOG_SHARE%" goto :skip_logging
echo %DATE% %TIME% LOGIN  %USERNAME% %COMPUTERNAME% %USERDOMAIN% >> "%LOG_SHARE%\%COMPUTERNAME%.log" 2>nul
:skip_logging

:: ---- Map common drive ----
net use %COMMON_DRIVE% /delete /y >nul 2>&1
net use %COMMON_DRIVE% "%COMMON_SHARE%" /persistent:no >nul 2>&1
if errorlevel 1 (
    echo [WARN] Could not map %COMMON_DRIVE% to %COMMON_SHARE%
)

:: ---- Map department drive based on AD group membership ----
:: Uses net localgroup to check group membership on the local machine —
:: for domain group checks, replace with a GPRESULT-based check or use
:: the environment variable approach below if the department is passed
:: as a login variable from GPO preferences.
::
:: If your GPO sets a department environment variable, use that here:
::   if "%DEPT%"=="Engineering" set DEPT_SHARE=%DEPT_MAP_ROOT%\Engineering
::
:: Otherwise, the fallback is net user to read the Department AD attribute:
for /f "tokens=2 delims=:" %%a in ('net user %USERNAME% /domain 2^>nul ^| findstr /i "Department"') do (
    set DEPT_RAW=%%a
)
:: Strip leading space from net user output
set DEPT_CLEAN=%DEPT_RAW: =%

if not "%DEPT_CLEAN%"=="" (
    set DEPT_DRIVE=H:
    net use !DEPT_DRIVE! /delete /y >nul 2>&1
    net use !DEPT_DRIVE! "%DEPT_MAP_ROOT%\!DEPT_CLEAN!" /persistent:no >nul 2>&1
)

:: ---- Set common environment variables ----
setx COMPANY_INTRANET "https://intranet.internal" /m >nul 2>&1
setx HELPDESK_QUEUE "https://helpdesk.internal/new-ticket" /m >nul 2>&1

endlocal
goto :eof
