@echo off
::
:: service-health\check-disk-space.bat
::
:: PURPOSE
::   Checks free space on all local fixed drives and logs an alert
::   if any fall below the threshold percentage. Designed to run
::   as a scheduled task and optionally write to a central alert log.
::
:: LIMITATION
::   Batch arithmetic is 32-bit signed integer only — this script
::   correctly handles disks up to ~2TB before the percentage
::   calculation risks overflow. For larger disks, use the PowerShell
::   version (monitor-disk-inode-thresholds.sh equivalent).

@echo off
setlocal EnableDelayedExpansion

set THRESHOLD_PCT=15
set ALERT_LOG=\\fileserver\IT-Logs\disk-alerts\%COMPUTERNAME%.log
set ALERT_FOUND=0

for /f "tokens=1,2,3,4" %%a in ('wmic logicaldisk where "DriveType=3" get DeviceID^,Size^,FreeSpace^,VolumeName /format:csv 2^>nul ^| findstr /v "^$" ^| findstr /v "Node"') do (
    set DRIVE_ID=%%b
    set FREE=%%c
    set SIZE=%%d

    :: Skip if size or free is empty (wmic sometimes returns blank rows)
    if "!SIZE!"=="" goto :next_drive
    if "!FREE!"=="" goto :next_drive
    if "!SIZE!"=="0" goto :next_drive

    :: Calculate percentage free using integer division.
    :: wmic returns bytes — divide down to MB first to avoid
    :: overflow on large disks in 32-bit batch arithmetic.
    set /a SIZE_MB=!SIZE:~0,-6!
    set /a FREE_MB=!FREE:~0,-6!
    if !SIZE_MB! lss 1 goto :next_drive
    set /a FREE_PCT=(!FREE_MB! * 100) / !SIZE_MB!

    if !FREE_PCT! lss %THRESHOLD_PCT% (
        set ALERT_FOUND=1
        echo [%DATE% %TIME%] ALERT Drive !DRIVE_ID! on %COMPUTERNAME%: !FREE_PCT!%% free (threshold: %THRESHOLD_PCT%%%)
        if exist "%ALERT_LOG%" (
            echo [%DATE% %TIME%] DISK_LOW %COMPUTERNAME% !DRIVE_ID! !FREE_PCT!%% >> "%ALERT_LOG%"
        )
    ) else (
        echo [%DATE% %TIME%] OK    Drive !DRIVE_ID!: !FREE_PCT!%% free
    )
    :next_drive
)

endlocal
if "%ALERT_FOUND%"=="1" exit /b 1
goto :eof
