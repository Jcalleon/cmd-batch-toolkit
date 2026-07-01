@echo off
::
:: system-inventory\report-installed-software.bat
::
:: PURPOSE
::   Produces a list of installed software by reading the Windows
::   Installer registry keys directly, rather than using
::   `wmic product get` — which is correct but triggers a Windows
::   Installer consistency check that makes it 10-60x slower than
::   the registry approach and sometimes causes unexpected MSI
::   repairs to run mid-query.
::
:: OUTPUT FORMAT
::   Name | Version | Publisher | InstallDate
::   One line per installed application, tab-separated, written to
::   a share or local temp path.

@echo off
setlocal EnableDelayedExpansion

set INVENTORY_SHARE=\\fileserver\IT-Inventory\software
set DATESTAMP=%DATE:~10,4%%DATE:~4,2%%DATE:~7,2%
set OUTFILE=%COMPUTERNAME%_software_%DATESTAMP%.txt

if exist "%INVENTORY_SHARE%" (
    set OUTPATH=%INVENTORY_SHARE%\%OUTFILE%
) else (
    set OUTPATH=%TEMP%\%OUTFILE%
    echo [WARN] Inventory share unreachable. Writing to %OUTPATH%
)

(
echo Software Inventory: %COMPUTERNAME%
echo Collected: %DATE% %TIME%
echo Name^|Version^|Publisher^|InstallDate
echo ----------------------------------------

:: 64-bit installed applications
for /f "tokens=*" %%k in ('reg query "HKLM\SOFTWARE\Microsoft\Windows\CurrentVersion\Uninstall" 2^>nul') do (
    call :read_entry "%%k"
)

:: 32-bit applications on 64-bit Windows (WOW6432Node)
for /f "tokens=*" %%k in ('reg query "HKLM\SOFTWARE\WOW6432Node\Microsoft\Windows\CurrentVersion\Uninstall" 2^>nul') do (
    call :read_entry "%%k"
)

:: Per-user installed applications
for /f "tokens=*" %%k in ('reg query "HKCU\SOFTWARE\Microsoft\Windows\CurrentVersion\Uninstall" 2^>nul') do (
    call :read_entry "%%k"
)
) > "%OUTPATH%" 2>&1

echo Software inventory written to: %OUTPATH%
endlocal
goto :eof

:read_entry
setlocal EnableDelayedExpansion
set KEY=%~1
set APPNAME=
set APPVER=
set PUBLISHER=
set INSTALLDATE=

for /f "tokens=1,2,*" %%a in ('reg query "%KEY%" /v DisplayName 2^>nul') do (
    if "%%a"=="DisplayName" set APPNAME=%%c
)
:: Skip entries with no DisplayName — these are sub-keys or orphaned
:: installer records, not actual installed applications.
if "!APPNAME!"=="" (
    endlocal
    goto :eof
)

for /f "tokens=1,2,*" %%a in ('reg query "%KEY%" /v DisplayVersion 2^>nul') do (
    if "%%a"=="DisplayVersion" set APPVER=%%c
)
for /f "tokens=1,2,*" %%a in ('reg query "%KEY%" /v Publisher 2^>nul') do (
    if "%%a"=="Publisher" set PUBLISHER=%%c
)
for /f "tokens=1,2,*" %%a in ('reg query "%KEY%" /v InstallDate 2^>nul') do (
    if "%%a"=="InstallDate" set INSTALLDATE=%%c
)

echo !APPNAME!^|!APPVER!^|!PUBLISHER!^|!INSTALLDATE!

endlocal
goto :eof
