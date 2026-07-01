@echo off
::
:: user-access\audit-local-admins.bat
::
:: PURPOSE
::   Reports all members of the local Administrators group on this
::   machine, writing output to a central share for aggregated review.
::   Designed for environments without a domain-level tool (LAPS
::   reporting, AD audit solution) that already provides this view.
::
::   Run as a scheduled task or startup script across the fleet to
::   build a point-in-time "who has local admin on what machine"
::   inventory — the batch equivalent of audit-sudoers.sh from
::   bash-ops-toolkit, for Windows local admin.

@echo off
setlocal

set REPORT_SHARE=\\fileserver\IT-Logs\local-admin-audit
set DATESTAMP=%DATE:~10,4%%DATE:~4,2%%DATE:~7,2%

if exist "%REPORT_SHARE%" (
    set OUTPATH=%REPORT_SHARE%\%COMPUTERNAME%_%DATESTAMP%.txt
) else (
    set OUTPATH=%TEMP%\local-admins_%COMPUTERNAME%.txt
)

(
echo Local Administrators Audit
echo Machine: %COMPUTERNAME%
echo Domain:  %USERDOMAIN%
echo Date:    %DATE% %TIME%
echo ========================================
net localgroup Administrators
echo ========================================
echo.
echo -- Nested group expansion (if any AD groups are members) --
:: This lists members of the Administrators group. For AD group members,
:: the actual users inside those AD groups are not expanded here —
:: that expansion requires net group /domain or PowerShell's
:: Get-ADGroupMember, neither of which is reliably available in a
:: batch-only environment. Flag any AD group names for manual follow-up.
for /f "tokens=*" %%m in ('net localgroup Administrators 2^>nul ^| findstr /v "^The\|^Alias\|^Comment\|^Members\|^-\|^$\|^Command"') do (
    echo Member: %%m
    :: Check if the member looks like a domain group (contains \) and flag it
    echo %%m | findstr "\\" >nul
    if not errorlevel 1 (
        echo        [NOTE] Domain account/group -- verify membership via AD tools
    )
)
) > "%OUTPATH%" 2>&1

echo Local admin audit written to: %OUTPATH%
endlocal
goto :eof
