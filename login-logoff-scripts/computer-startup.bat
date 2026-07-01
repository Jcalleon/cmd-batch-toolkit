@echo off
::
:: login-logoff-scripts\computer-startup.bat
::
:: PURPOSE
::   GPO computer startup script — runs as SYSTEM at boot before any
::   user logs in. Writes a startup event to a log share, confirms
::   the machine can reach key internal services, and applies any
::   machine-level settings that need refreshing at every boot.
::
::   Deployed via Group Policy:
::   Computer Configuration > Windows Settings > Scripts > Startup
::
:: IMPORTANT
::   This runs as SYSTEM with no user context. Drive letters mapped
::   here are in the SYSTEM session, not visible to users — use this
::   for SYSTEM-level operations only, not for user drive mappings
::   (those belong in user-login.bat).

@echo off
setlocal

set LOG_SHARE=\\fileserver\IT-Logs\startup-events
set TIMESTAMP=%DATE:~10,4%-%DATE:~4,2%-%DATE:~7,2%

:: ---- Log the startup event ----
if exist "%LOG_SHARE%" (
    echo %DATE% %TIME% STARTUP %COMPUTERNAME% %OS% >> "%LOG_SHARE%\%COMPUTERNAME%.log" 2>nul
)

:: ---- Confirm network connectivity to critical internal hosts ----
:: A startup script that fails silently because the network wasn't up
:: yet is a common cause of "why is the drive not mapped" help desk
:: tickets. Ping three times with a short timeout; log if any fail.
set DOMAIN_CONTROLLER=dc01.corp.internal
ping -n 3 -w 1000 %DOMAIN_CONTROLLER% >nul 2>&1
if errorlevel 1 (
    if exist "%LOG_SHARE%" (
        echo %DATE% %TIME% WARN_NO_DC_CONNECTIVITY %COMPUTERNAME% >> "%LOG_SHARE%\connectivity-failures.log" 2>nul
    )
)

:: ---- Disable NetBIOS over TCP/IP on all adapters ----
:: NetBIOS is a legacy protocol that enables LLMNR/NBT-NS poisoning
:: attacks (Responder, etc.) and should be disabled on any machine
:: not running legacy applications that specifically require it.
:: This is a registry-based change that persists until overwritten —
:: idempotent on repeated runs.
for /f "tokens=1 delims==" %%a in ('reg query HKLM\SYSTEM\CurrentControlSet\services\NetBT\Parameters\Interfaces 2^>nul') do (
    reg add "%%a" /v NetbiosOptions /t REG_DWORD /d 2 /f >nul 2>&1
)

endlocal
goto :eof
