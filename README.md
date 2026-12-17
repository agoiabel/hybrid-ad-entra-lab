# Active Directory on Azure: a tiered domain built from PowerShell

An Active Directory domain for Kestrel, designed and built entirely from PowerShell on an Azure VM: an OU structure ready for Microsoft Entra ID sync, AGDLP groups, a Tier 0 admin model, fine-grained password policies and group managed service accounts.

Full write-up: **[agoiabel.com/projects/hybrid-identity](https://agoiabel.com/projects/hybrid-identity/)**

## Problem

Kestrel kept separate accounts in Active Directory and in the cloud, so staff had two passwords, and leavers disabled on-premises stayed active in Microsoft 365. Helpdesk staff were Domain Admins, only so they could reset passwords. Synchronising a directory like that to Entra ID would copy its problems into the cloud.

This phase rebuilds the directory on purpose: access follows groups, admin rights are separated from day-to-day accounts, services stop relying on hand-set passwords, and the whole build can be repeated from this repository. Synchronising to Entra ID is the next phase.

## Architecture

![Architecture: DC01 on an Azure VNet reached through Bastion, hosting corp.agoiabel.com with OU=Kestrel; PowerShell scripts build it; Entra ID Cloud Sync is the next phase](docs/architecture.svg)

| Decision | Choice | Why |
|---|---|---|
| Host | Windows Server 2022 VM on Azure, static IP 172.16.0.4, VNet DNS pointed at it | A domain controller must be the DNS server its clients use |
| Access | Azure Bastion, no inbound ports | RDP without exposing 3389 to the internet |
| OU design | `OU=Kestrel` split by account type: Users (per department), Groups, Admins, ServiceAccounts, Computers, Disabled | Policies, delegation and sync scope target an OU, not a list of names |
| Groups | AGDLP | Permissions name one Domain Local group, never people |
| Admins | Separate `adm-t0-*` account per admin, in Protected Users, not delegable | Admin credentials never used for email or browsing |
| Admin passwords | Fine-grained password policy for Domain Admins | Stronger rules for admins without forcing them on every user |
| Service accounts | Group managed service accounts | AD generates and rotates the password; nobody knows it |
| Sign-in name | UPN suffix `kestrel.agoiabel.com` | A domain Entra ID can verify, ready for sync |
| Sync scope (next phase) | `OU=Users` and `OU=Groups` only | Admin and service accounts never leave AD |

## What is built

| Step | Script | What it does | Evidence |
|---|---|---|---|
| 1 | `01-Install-ADDS.ps1` | AD DS and DNS; new forest `corp.agoiabel.com` (NetBIOS `KESTREL`) | [domain](docs/img/domain-ready.png) · [roles](docs/img/server-manager-roles.png) |
| 2 | `02-New-OUs.ps1` | `OU=Kestrel` tree and UPN suffixes | [OU tree](docs/img/ou-structure.png) |
| 3 | `03-Import-Users.ps1` | Staff from `data/users.csv` into their department OU; skips existing users, so it is also the joiner script | [users and groups](docs/img/import-users-groups.png) |
| 3 | `04-New-Groups.ps1` | Global and Domain Local groups, nesting, and the Finance share permissioned through `DL-FinanceShare-Modify` | [share permissions](docs/img/agdlp-share-permissions.png) |
| 4 | `06-Admin-Tiering.ps1` | Tier 0 account `adm-t0-sara.lind` in Domain Admins and Protected Users; day-to-day account keeps no admin rights | [tiering](docs/img/admin-tiering.png) |
| 5 | Default Domain Policy (GPMC) | 14-character passwords; lockout after 5 attempts for 15 minutes | [lockout policy](docs/img/lockout-policy.png) |
| 5 | `08-Set-AdminPasswordPolicy.ps1` | Fine-grained policy for Domain Admins: 20 characters, 24 remembered, lockout after 3; GPO report to `reports/` | [resultant policy](docs/img/admin-password-policy.png) |
| 6 | `07-New-ServiceAccounts.ps1` | gMSA `gmsa-report` for DC01 (30-day rotation), next to a legacy never-expiring account for contrast | [gMSA](docs/img/gmsa.png) |

## Results

- [x] Domain built from the scripts in this repository
- [x] Staff, admin and service accounts in separate OUs
- [x] Share access granted to one Domain Local group, never to people
- [x] Admin work on a separate Tier 0 account in Protected Users
- [x] Stricter password policy for admins than for staff
- [x] Service account with a password AD owns and rotates
- [ ] AD password works in Entra ID (password hash sync)
- [ ] Leaver disabled in AD is blocked in Entra ID within minutes
- [ ] Helpdesk can reset passwords and nothing else (`05-Delegate-Helpdesk.ps1`)
- [ ] Stale-account report from one command (`09-Get-StaleAccounts.ps1`)

## Next phase: Entra ID sync

- Microsoft Entra Cloud Sync with password hash sync, scoped to `OU=Users` and `OU=Groups`.
- Joiner, mover and leaver end to end with `scripts/jml/Invoke-Mover.ps1` and `Invoke-Leaver.ps1`, checked in Entra ID.
- Helpdesk delegation tested from a helpdesk account.
- Stale-account and security-event reports (`09`, `10`).

## In production I would

- Run at least two domain controllers, in different availability zones.
- Remove the build account (`kadmin`) from Domain Admins, keep the group otherwise empty, and grant admin rights just in time.
- Do Tier 0 admin work only from dedicated admin workstations.
- Create the KDS root key and wait for replication, instead of back-dating it as a single-DC shortcut.
- Use LDAPS for anything that binds to the directory, and forward the security log to a SIEM.
- Define the VM and network as code alongside these scripts.

## Rebuild

1. Azure: a Windows Server 2022 VM with a static private IP (172.16.0.4) and Azure Bastion; no inbound rules.
2. Run `scripts/01-Install-ADDS.ps1`. After the restart, set the VNet DNS server to 172.16.0.4.
3. Run `02` to `04`, then `06` and `07`.
4. Set the domain password and lockout policy in the Default Domain Policy (GPMC), then run `08`.

Every password is prompted at run time. None are stored in this repository.
