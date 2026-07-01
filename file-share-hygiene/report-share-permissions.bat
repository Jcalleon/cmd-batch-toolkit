@echo off
::
:: file-share-hygiene\report-share-permissions.bat
::
:: PURPOSE
::   Lists all SMB shares on this machine and their share-level
::   permissions using net share and icacls — a quick inventory of
::   what this server is sharing and who has access, written to a
::   file for share permission review or incident triage.
::
:: NOTE ON SHARE VS NTFS PERMISSIONS
::   Windows applies BOTH share-level and NTFS permissions — effective
::   access is the more restrictive of the two. This script captures
::   share-level permissions (net share) and NTFS permissions (icacls).
::   Both are needed for a complete access review. Shares that show
::   "Everyone / Full Control" at the share level but restricted NTFS
::   are common and not necessarily a problem — the NTFS ACL is the
::   effective control. Shares with "Everyone / Full Control" at BOTH
::   levels are the actual risk.

@echo off
setlocal

set OUTPATH=%TEMP%\share-permissions-%COMPUTERNAME%.txt

(
echo Share Permissions Report
echo Machine: %COMPUTERNAME%
echo Date: %DATE% %TIME%
echo ========================================
echo.

for /f "tokens=1" %%s in ('net share 2^>nul ^| findstr /v "^Share\|^---\|^The\|^$\|^Remark"') do (
    set SHARE_NAME=%%s
    :: Skip empty and header lines
    if not "!SHARE_NAME!"=="" (
        echo === Share: !SHARE_NAME! ===
        net share "!SHARE_NAME!" 2>nul
        echo.
        echo NTFS permissions on share path:
        :: Get the path of this share, then run icacls on it
        for /f "tokens=2 delims=:" %%p in ('net share "!SHARE_NAME!" 2^>nul ^| findstr /i "Path"') do (
            set SHARE_PATH=%%p
            :: Remove leading space from net share output
            for /f "tokens=* delims= " %%t in ("!SHARE_PATH!") do set SHARE_PATH=%%t
            icacls "!SHARE_PATH!" 2>nul
        )
        echo.
    )
)
) > "%OUTPATH%" 2>&1

echo Share permissions report written to: %OUTPATH%
endlocal
goto :eof
