# Hybrid identity lab: on-prem AD synced to Entra (CodeNest)

A one-DC Active Directory domain for CodeNest (`corp.agoiabel.com`, NetBIOS `CODENEST`), designed and built entirely from PowerShell on an Azure VM, then synced to Microsoft Entra ID with Cloud Sync and password hash sync. It has an OU structure ready for sync, AGDLP groups, a Tier 0 admin model, fine-grained password policies, OU-linked GPOs and group managed service accounts.

Full write-up: **[agoiabel.com/projects/hybrid-identity](https://agoiabel.com/projects/hybrid-identity/)**

## Problem

CodeNest kept separate accounts in Active Directory and in the cloud, so staff had two passwords, and leavers disabled on-premises stayed active in Microsoft 365. Helpdesk staff were Domain Admins, only so they could reset passwords. Synchronising a directory like that to Entra ID would copy its problems into the cloud.

This project rebuilds the directory on purpose: access follows groups, admin rights are separated from day-to-day accounts, services stop relying on hand-set passwords, and the whole build can be repeated from this repository. Then the directory is synced to Entra ID.

## Architecture

![Architecture: DC01 on an Azure VNet reached through Bastion, hosting corp.agoiabel.com with OU=CodeNest; Users and Groups sync to Entra ID with Cloud Sync, while Admins, ServiceAccounts and Disabled stay in AD; PowerShell scripts in Git build it](docs/architecture.svg)

> The screenshots were captured during an earlier build under the name Kestrel (`OU=Kestrel`, NetBIOS `KESTREL`). The scripts now build CodeNest.

| Decision | Choice | Why |
|---|---|---|
| Host | Windows Server 2022 VM on Azure, static IP 172.16.0.4, VNet DNS pointed at it | A domain controller must be the DNS server its clients use |
| Access | Azure Bastion, no inbound ports | RDP without exposing 3389 to the internet |
| OU design | `CodeNest › Users (Staff, Contractors) · Computers (Laptops, Shared) · Groups · Admins · ServiceAccounts · Disabled` | OUs follow lifecycle and policy: staff and contractors expire differently, laptops and shared PCs get different rules |
| Departments | Groups (`GG-Engineering`, `GG-Sales`, `GG-Finance`, `GG-IT`), filled from the Department attribute | A department move is a group change, not an OU move |
| Groups | AGDLP: `GG-Finance` → `DL-FinanceShare-Modify` → Modify on the Finance share | Permissions name one Domain Local group, never people |
| Admins | Separate `adm-t0-*` account per admin, in Protected Users, not delegable | Admin credentials never used for email or browsing |
| Admin passwords | Fine-grained password policy for Domain Admins | Stronger rules for admins without forcing them on every user |
| Computer policy | Baseline GPO on `Computers`, stricter GPOs on `Laptops` and `Shared` | The GPO linked closest to the computer wins |
| Service accounts | Group managed service accounts | AD generates and rotates the password; nobody knows it |
| Sign-in name | UPN suffix `codenest.agoiabel.com` | A domain Entra ID can verify |
| Sync | Microsoft Entra Cloud Sync with password hash sync, scoped to `OU=Users` and `OU=Groups` only | Admin accounts, service accounts and leavers never leave AD |

## What is built

| Step | Script | What it does | Evidence |
|---|---|---|---|
| 1 | `01-Install-ADDS.ps1` | AD DS and DNS; new forest `corp.agoiabel.com` (NetBIOS `CODENEST`) | [domain](docs/img/domain-ready.png) · [roles](docs/img/server-manager-roles.png) |
| 2 | `02-New-OUs.ps1` | `OU=CodeNest` tree and UPN suffixes | [OU tree](docs/img/ou-structure.png) |
| 3 | `03-Import-Users.ps1` | People from `data/users.csv`: staff into `Users\Staff`, contractors into `Users\Contractors` with an expiry date; skips existing users, so it is also the joiner script | [users and groups](docs/img/import-users-groups.png) |
| 3 | `04-New-Groups.ps1` | Department, Helpdesk and Contractors Global groups, the Domain Local group, nesting, and the Finance share permissioned through `DL-FinanceShare-Modify` | [share permissions](docs/img/agdlp-share-permissions.png) |
| 4 | `05-Delegate-Helpdesk.ps1` | `GG-Helpdesk` can reset passwords and unlock accounts in `OU=Users`, and nothing else | |
| 4 | `06-Admin-Tiering.ps1` | Tier 0 account `adm-t0-sara.lind` in Domain Admins and Protected Users; day-to-day account keeps no admin rights | [tiering](docs/img/admin-tiering.png) |
| 5 | Default Domain Policy (GPMC) | 14-character passwords; lockout after 5 attempts for 15 minutes | [lockout policy](docs/img/lockout-policy.png) |
| 5 | `08-Set-AdminPasswordPolicy.ps1` | Fine-grained policy for Domain Admins: 20 characters, 24 remembered, lockout after 3; GPO report to `reports/` | [resultant policy](docs/img/admin-password-policy.png) |
| 5 | `08b-New-GPOs.ps1` | New computers land in `Laptops`; idle lock after 15 minutes (baseline), 10 (laptops), 5 (shared PCs, with loopback and no Control Panel) | |
| 6 | `07-New-ServiceAccounts.ps1` | gMSA `gmsa-report` for DC01 (30-day rotation), next to a legacy never-expiring account for contrast | [gMSA](docs/img/gmsa.png) |
| 7 | Cloud Sync (Entra portal) | Agent, scope `OU=Users` and `OU=Groups`, password hash sync | |
| 8 | `jml/Invoke-Mover.ps1`, `jml/Invoke-Leaver.ps1` | Mover and leaver, checked end to end in Entra ID | |
| 9 | `09-Get-StaleAccounts.ps1`, `10-Get-AuditEvents.ps1` | Stale-account and security-event reports | |

## Results

- [x] Domain built from the scripts in this repository
- [x] Staff, contractor, admin and service accounts in separate OUs
- [x] Share access granted to one Domain Local group, never to people
- [x] Admin work on a separate Tier 0 account in Protected Users
- [x] Stricter password policy for admins than for staff
- [x] Service account with a password AD owns and rotates
- [ ] AD password works in Entra ID (password hash sync)
- [ ] Leaver disabled in AD is blocked in Entra ID within minutes
- [ ] Helpdesk can reset passwords and nothing else
- [ ] Stale-account report from one command

## In production I would

- Run at least two domain controllers, in different availability zones.
- Remove the build account (`kadmin`) from Domain Admins, keep the group otherwise empty, and grant admin rights just in time.
- Do Tier 0 admin work only from dedicated admin workstations.
- Create the KDS root key and wait for replication, instead of back-dating it as a single-DC shortcut.
- Use LDAPS for anything that binds to the directory, and forward the security log to a SIEM.
- Define the VM and network as code alongside these scripts.

## Rebuild

Build order: design on paper → server (portal) → `01` promote → `02` OUs → `03` users → `04` groups → `05` helpdesk → `06` Tier 0 → `08` password policies → `08b` GPOs → `07` service accounts → Cloud Sync (portal) → `jml/` → `09` → `10`.

1. Azure: a Windows Server 2022 VM with a static private IP (172.16.0.4) and Azure Bastion; no inbound rules.
2. Run `scripts/01-Install-ADDS.ps1`. After the restart, set the VNet DNS server to 172.16.0.4.
3. Run `02` to `06`.
4. Set the domain password and lockout policy in the Default Domain Policy (GPMC), then run `08` and `08b`.
5. Run `07`.
6. Entra: verify `codenest.agoiabel.com`, install the Cloud Sync agent, and configure the scope and password hash sync.
7. Run the `jml/` scripts, then `09` and `10`.

Every script is safe to run twice: existing objects are skipped. Every password is prompted at run time. None are stored in this repository.

To run a script on the server:

```powershell
Set-ExecutionPolicy -Scope Process Bypass -Force
Get-ChildItem C:\Lab -Recurse | Unblock-File
cd C:\Lab\hybrid-ad-entra-lab-master\scripts
.\04-New-Groups.ps1
```
