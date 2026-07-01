@echo off
::
:: system-inventory\collect-network-state.bat
::
:: PURPOSE
::   Captures the current network state — active TCP connections,
::   listening ports with owning PIDs, the routing table, and ARP
::   cache — to a timestamped file. Useful both as a scheduled
::   inventory task and as a first-response data collection step
::   during a security incident on a machine where PowerShell
::   isn't available.
::
:: INCIDENT RESPONSE NOTE
::   If running this as part of incident triage, run it BEFORE
::   anything else — active connections and listening ports can
::   disappear quickly after an attacker detects investigation
::   activity. The timestamp in the output file is your evidence
::   of when this state was captured.

@echo off
setlocal

set DATESTAMP=%DATE:~10,4%%DATE:~4,2%%DATE:~7,2%
set TIMESTAMP=%DATE:~10,4%-%DATE:~4,2%-%DATE:~7,2%_%TIME:~0,2%%TIME:~3,2%%TIME:~6,2%
set TIMESTAMP=%TIMESTAMP: =0%
set OUTFILE=%TEMP%\netstate_%COMPUTERNAME%_%TIMESTAMP%.txt

(
echo Network State Capture
echo Host: %COMPUTERNAME%
echo Time: %DATE% %TIME%
echo ========================================
echo.

echo -- Active TCP Connections (with PID) --
:: -a: all connections and listening ports
:: -n: numeric addresses (faster, no DNS lookups)
:: -o: show owning process ID
netstat -ano

echo.
echo -- Process-to-Port Mapping --
:: -b adds the executable name to each connection — requires elevation.
:: This will fail gracefully (show connections without exe names)
:: if not running as admin; don't let that stop the rest of the capture.
netstat -anob 2>nul || netstat -ano

echo.
echo -- Routing Table --
route print

echo.
echo -- ARP Cache --
arp -a

echo.
echo -- DNS Cache --
ipconfig /displaydns

echo.
echo -- Active Network Shares (this machine is sharing) --
net share

echo.
echo -- Connected Network Shares (this machine is accessing) --
net use

) > "%OUTFILE%" 2>&1

echo Network state captured to: %OUTFILE%
endlocal
goto :eof
