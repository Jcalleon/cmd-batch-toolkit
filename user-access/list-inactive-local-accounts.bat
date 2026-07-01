@echo off
::
:: user-access\list-inactive-local-accounts.bat
::
:: PURPOSE
::   Lists local user accounts that have never logged in or whose
::   last login was recorded as a specific date, using net user to
::   read the last logon date. Flags accounts that appear stale for
::   manual review.
::
:: LIMITATION
::   net user's "Last logon" field reflects the last interactive
::   logon to THIS machine specifically — not network logons, and not
::   logons to other machines in the domain. For a domain-wide last
::   logon view, use Get-ADLastLogon.ps1 from the PowerShell toolkit.
::   This script is specifically for local account management on
::   standalone machines or workgroup members.

@echo off
setlocal EnableDelayedExpansion

set OUTPATH=%TEMP%\local-account-audit_%COMPUTERNAME%.txt

(
echo Local Account Audit
echo Machine: %COMPUTERNAME%
echo Date: %DATE% %TIME%
echo ========================================
echo.

for /f "tokens=*" %%u in ('net user 2^>nul ^| findstr /v "^User\|^---\|^The\|^$"') do (
    for %%a in (%%u) do (
        set USERNAME=%%a
        if not "!USERNAME!"=="" (
            echo --- Account: !USERNAME! ---
            net user "!USERNAME!" 2>nul | findstr /i "Last logon\|Account active\|Password expires\|Password last set\|Account expires"
            echo.
        )
    )
)
) > "%OUTPATH%" 2>&1

echo Local account audit written to: %OUTPATH%
endlocal
goto :eof
