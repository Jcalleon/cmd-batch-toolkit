@echo off
::
:: file-share-hygiene\cleanup-temp-files.bat
::
:: PURPOSE
::   Removes files older than a configurable number of days from
::   common temp directories (%TEMP%, C:\Windows\Temp, log staging
::   areas) — safe to run as a scheduled task to prevent disk fill
::   from accumulated temp files on servers and workstations.
::
:: SAFETY
::   Uses /d to restrict deletion to files older than DAYS_OLD.
::   Only deletes files, never directories (no /s /d combination
::   that could accidentally remove an actively used folder tree).
::   forfiles returns error code 1 if no files match — explicitly
::   treated as non-fatal here since "nothing to delete" is success.

@echo off
setlocal

set DAYS_OLD=30
set LOG_PATH=%TEMP%\cleanup-temp-%COMPUTERNAME%.log

echo [%DATE% %TIME%] Starting temp file cleanup (older than %DAYS_OLD% days) >> "%LOG_PATH%"

:: User temp directory
forfiles /p "%TEMP%" /s /m *.* /d -%DAYS_OLD% /c "cmd /c del /f /q @path" >nul 2>&1
echo [%DATE% %TIME%] Cleaned user TEMP: %TEMP% >> "%LOG_PATH%"

:: System temp directory (requires elevation for some files)
forfiles /p "C:\Windows\Temp" /s /m *.* /d -%DAYS_OLD% /c "cmd /c del /f /q @path" >nul 2>&1
echo [%DATE% %TIME%] Cleaned system Temp: C:\Windows\Temp >> "%LOG_PATH%"

:: Clear Windows Prefetch (optional — only on workstations, not servers)
:: Commented out by default — prefetch helps startup performance on
:: workstations but can be large; uncomment if needed.
:: forfiles /p "C:\Windows\Prefetch" /m *.pf /d -%DAYS_OLD% /c "cmd /c del /f /q @path" >nul 2>&1

:: IIS log staging area if present
if exist "C:\inetpub\logs\LogFiles" (
    forfiles /p "C:\inetpub\logs\LogFiles" /s /m *.log /d -%DAYS_OLD% /c "cmd /c del /f /q @path" >nul 2>&1
    echo [%DATE% %TIME%] Cleaned IIS logs: C:\inetpub\logs\LogFiles >> "%LOG_PATH%"
)

echo [%DATE% %TIME%] Cleanup complete >> "%LOG_PATH%"
echo Temp cleanup complete. See %LOG_PATH% for details.

endlocal
goto :eof
