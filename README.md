# CMD/Batch Scripting Toolkit

> Legacy Windows operations using native CMD/Batch — login/logoff GPO scripts, system inventory, service health checks, user access auditing, and file/share hygiene. 14 scripts across 6 domains. Intentionally the smallest toolkit in this family.

[![Batch](https://img.shields.io/badge/Windows%20Batch-XP%2B-blue)](https://docs.microsoft.com/en-us/windows-server/administration/windows-commands/batch)
[![License](https://img.shields.io/badge/License-MIT-green)](LICENSE)
[![Scripts](https://img.shields.io/badge/Scripts-14-orange)](.)

---

## Author

**Jacob Calleon** | CISSP, CompTIA Network+ | M.S. Cybersecurity (Purdue, 3.82 GPA)
Last in the set of companion toolkits: [PowerShell Security Toolkit](https://github.com/jcalleon/powershell-security-toolkit), [Bash Ops Toolkit](https://github.com/jcalleon/bash-ops-toolkit), [Python Security Automation](https://github.com/jcalleon/python-security-automation), [Ansible Infrastructure Toolkit](https://github.com/jcalleon/ansible-infra-toolkit), [Terraform Multi-Cloud Toolkit](https://github.com/jcalleon/terraform-multicloud-toolkit), [Azure CLI Toolkit](https://github.com/jcalleon/azure-cli-toolkit).

---

## Why This Repo Exists (and Why It's Small)

CMD/Batch is a genuinely limited language — no objects, no proper error handling, 32-bit integer arithmetic, string manipulation that requires counter-intuitive workarounds for anything non-trivial. The PowerShell toolkit covers almost everything batch can do, and does it better. **This repo exists for one specific real-world constraint: environments where PowerShell execution is unavailable or restricted.**

That constraint is real and common: Group Policy can block PowerShell execution (and should, on some user workstations). AppLocker/WDAC policies may allow `.bat`/`.cmd` while blocking `.ps1`. GPO logon/logoff scripts require `.bat` or `.cmd` — they don't run `.ps1` without a wrapper and execution policy change. Legacy Server 2008/2012 environments that never got PowerShell 5. Locked-down kiosk machines.

For anything beyond those specific cases, the PowerShell toolkit is the correct answer. If you're writing batch because "batch is simpler," that's usually not true for anything more than ten lines — use PowerShell. These scripts exist because batch is **required** in their deployment context, not because it's preferable.

---

## Repository Structure

```
cmd-batch-toolkit/
├── login-logoff-scripts/    # 3 scripts — GPO user login, user logoff, machine startup
├── system-inventory/         # 3 scripts — System info, network state, installed software (registry, not slow wmic product)
├── service-health/            # 2 scripts — Critical service watchdog with restart, disk space alert
├── user-access/                # 2 scripts — Local admin audit, inactive local account lister
├── file-share-hygiene/      # 2 scripts — Temp file cleanup, share permissions reporter
└── scheduled-tasks/          # 2 scripts — Custom task lister (non-Microsoft only), task creation template
```

---

## Specific Technical Choices Worth Noting

**`report-installed-software.bat` reads from registry keys, not `wmic product get`.** The wmic approach is correct but triggers Windows Installer to verify every installed package — it takes 30-60 seconds on a machine with many applications and sometimes causes unexpected MSI repairs. The registry approach (`HKLM\...\Uninstall`) is what PowerShell's `Get-ItemProperty` uses internally too; batch just has to do it the hard way through a `for /f` loop.

**`check-disk-space.bat` explicitly notes the 2TB arithmetic overflow limit.** Batch integers are 32-bit signed. A disk size in bytes overflows `set /a` on anything above about 2TB. The script divides down to MB first to push the limit to 2 petabytes, which is practically fine — but the comment is there so someone working with a large SAN doesn't get a silently wrong percentage.

**`create-scheduled-task.bat` never stores a password in the script itself.** It either prompts interactively (schtasks' built-in behavior when `/RP` is omitted for non-SYSTEM accounts) or reads the password from `%~1` so it can be passed from a wrapper that reads from a credential store, not hardcoded in source.

**Login scripts explain why they're batch, not PowerShell.** Every script in `login-logoff-scripts/` includes a comment explaining the specific deployment constraint that makes batch the right choice — not "batch is fine" but "PowerShell execution policy is commonly restricted on user workstations, which is why this needs to be a .bat."

---

## Quick Start

```batch
REM Deploy user-login.bat as a GPO logon script:
REM  User Configuration > Windows Settings > Scripts > Logon

REM Run system inventory on a machine (scheduled task):
REM  schtasks /create /tn "SystemInventory" /tr "C:\Scripts\collect-system-info.bat" /sc WEEKLY /st 03:00 /ru SYSTEM

REM Audit local admins across a fleet (run via RMM or PSExec):
psexec \\* -s C:\Scripts\audit-local-admins.bat

REM List all non-Microsoft scheduled tasks:
list-custom-scheduled-tasks.bat
```

---

## Requirements

Windows XP+ (most scripts), Windows Vista+ for `forfiles`, Windows 7+ for `icacls`. All scripts use only native Windows commands — no additional tools required beyond what ships with Windows.
