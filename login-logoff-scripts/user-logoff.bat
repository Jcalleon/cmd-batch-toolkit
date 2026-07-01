@echo off
::
:: login-logoff-scripts\user-logoff.bat
::
:: PURPOSE
::   GPO user logoff script — disconnects mapped drives cleanly and
::   logs the logoff event. Deployed via Group Policy:
::   User Configuration > Windows Settings > Scripts > Logoff.
::
:: NOTE ON LOGOFF SCRIPT TIMING
::   Windows gives logoff scripts limited time to run before the session
::   is forcibly terminated. This script is intentionally minimal —
::   only the cleanup operations that actually need to happen at logoff
::   are here. Anything that can wait until the next login (report
::   generation, log analysis) should be a scheduled task instead.

setlocal

set LOG_SHARE=\\fileserver\IT-Logs\login-events

:: ---- Log the logoff event ----
if exist "%LOG_SHARE%" (
    echo %DATE% %TIME% LOGOFF %USERNAME% %COMPUTERNAME% %USERDOMAIN% >> "%LOG_SHARE%\%COMPUTERNAME%.log" 2>nul
)

:: ---- Disconnect all mapped drives ----
:: /y suppresses the "are you sure" confirmation.
:: Errors (drives that weren't mapped) are suppressed — a drive that
:: wasn't connected producing an error at logoff is confusing to users
:: and actionable by nobody.
for %%d in (H: I: J: K: L: M: N: O: P: Q: R: S: T: U: V: W: X: Y: Z:) do (
    net use %%d /delete /y >nul 2>&1
)

endlocal
goto :eof
