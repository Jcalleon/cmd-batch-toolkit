@echo off
::
:: scheduled-tasks\list-custom-scheduled-tasks.bat
::
:: PURPOSE
::   Lists all scheduled tasks not published by Microsoft, their
::   run-as accounts, trigger types, and status — the data an
::   auditor needs to answer "what's running automatically on this
::   machine and as what identity," without requiring PowerShell's
::   Get-ScheduledTask cmdlet.
::
:: WHY NON-MICROSOFT ONLY
::   schtasks /query on a typical Windows Server returns hundreds of
::   built-in system tasks that are completely irrelevant for a
::   security review. Filtering to non-Microsoft publisher tasks
::   surfaces only the custom/third-party tasks that could have been
::   added by an attacker (persistence mechanism), an admin, or a
::   legitimate application installer.

@echo off
setlocal

set OUTPATH=%TEMP%\scheduled-tasks-%COMPUTERNAME%.txt

(
echo Scheduled Tasks Audit (non-Microsoft)
echo Machine: %COMPUTERNAME%
echo Date: %DATE% %TIME%
echo ========================================
echo TaskName, Status, RunAsUser, LastRunResult, NextRunTime
echo.

:: schtasks /query /fo CSV gives parseable output, but the "Author"
:: field isn't included in the basic CSV format — we use /v (verbose)
:: to get Author so we can filter out Microsoft tasks.
:: /fo CSV /v produces many columns; we extract the ones that matter.
schtasks /query /fo CSV /v 2>nul | findstr /v "Microsoft Corporation" | findstr /v "^\"HostName" | findstr /v "^$"
) > "%OUTPATH%" 2>&1

echo.
echo Full verbose dump (includes run-as accounts and triggers):
schtasks /query /fo LIST /v 2>nul | findstr /i "TaskName:\|Run As User:\|Status:\|Last Run Time:\|Next Run Time:\|Author:\|Task To Run:" >> "%OUTPATH%" 2>&1

echo Scheduled tasks report written to: %OUTPATH%
endlocal
goto :eof
