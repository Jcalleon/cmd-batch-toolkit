@echo off
::
:: system-inventory\collect-system-info.bat
::
:: PURPOSE
::   Collects a point-in-time snapshot of this machine's hardware,
::   OS version, and network configuration into a structured text
::   file — the batch equivalent of Get-ComputerSummary.ps1 in my
::   PowerShell toolkit, for environments where PS is unavailable.
::
:: OUTPUT
::   Writes to \\fileserver\IT-Inventory\<computername>_<date>.txt
::   or locally if the share is unreachable.
::
:: LIMITATIONS
::   wmic is deprecated in Windows 11 22H2+ in favor of PowerShell
::   Get-CimInstance. On modern builds, consider using the PowerShell
::   version of this script instead. This batch version exists for
::   Windows 10 and legacy Server 2016/2019 machines where wmic is
::   still available and PS execution is restricted.

@echo off
setlocal EnableDelayedExpansion

set INVENTORY_SHARE=\\fileserver\IT-Inventory
set DATESTAMP=%DATE:~10,4%%DATE:~4,2%%DATE:~7,2%
set OUTFILE=%COMPUTERNAME%_%DATESTAMP%.txt

:: Try the network share first; fall back to a local temp path
if exist "%INVENTORY_SHARE%" (
    set OUTPATH=%INVENTORY_SHARE%\%OUTFILE%
) else (
    set OUTPATH=%TEMP%\%OUTFILE%
    echo [WARN] Inventory share unreachable. Writing to %OUTPATH%
)

(
echo ========================================
echo SYSTEM INVENTORY: %COMPUTERNAME%
echo Collected: %DATE% %TIME%
echo Collected by: %USERNAME%
echo ========================================
echo.

echo -- OS --
wmic os get Caption,Version,BuildNumber,InstallDate,LastBootUpTime /format:list 2>nul

echo.
echo -- Computer System --
wmic computersystem get Name,Manufacturer,Model,TotalPhysicalMemory,NumberOfProcessors,Domain /format:list 2>nul

echo.
echo -- CPU --
wmic cpu get Name,NumberOfCores,NumberOfLogicalProcessors,MaxClockSpeed /format:list 2>nul

echo.
echo -- Disk --
wmic logicaldisk get DeviceID,Size,FreeSpace,FileSystem,VolumeName /format:list 2>nul

echo.
echo -- Network Adapters --
ipconfig /all

echo.
echo -- Installed Software (top 50 by name) --
wmic product get Name,Version,InstallDate 2>nul | sort | findstr /v /c:"Name " | head 2>nul
:: Note: 'wmic product get' triggers Windows Installer to verify every
:: installed package — it's slow (30-60s on machines with many packages)
:: and is the known cause of "why does it take forever" in batch inventory
:: scripts. If this step is consistently too slow in your environment,
:: replace with a reg query of the Uninstall keys below instead:
::
:: reg query HKLM\SOFTWARE\Microsoft\Windows\CurrentVersion\Uninstall /s /v DisplayName 2>nul | findstr "DisplayName"
:: reg query HKLM\SOFTWARE\WOW6432Node\Microsoft\Windows\CurrentVersion\Uninstall /s /v DisplayName 2>nul | findstr "DisplayName"

echo.
echo -- Local Administrators --
net localgroup administrators 2>nul

) > "%OUTPATH%" 2>&1

echo System inventory written to: %OUTPATH%
endlocal
goto :eof
