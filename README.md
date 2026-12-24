# Hybrid identity: Active Directory designed for Microsoft Entra ID

CodeNest, about ten staff in Engineering, IT, Finance and Sales plus one contractor, runs a traditional Active Directory and is moving to Microsoft Entra ID without breaking anyone's sign-in. This repository holds the AD side, built on an Azure VM, where every design decision is made for what should and shouldn't reach the cloud, and the Entra Cloud Sync phase that follows.

Full write-up: **[agoiabel.com/projects/hybrid-identity](https://agoiabel.com/projects/hybrid-identity/)**

**Status:** Phase 1 (design, Azure, domain controller, directory, least privilege, policy) is complete. Phase 2, the connection to Entra ID, is next.

## Why the AD design matters for Entra ID

Synchronising a directory copies its decisions into the cloud. Each AD decision here exists because of what it puts in Entra ID:

| AD decision | What it decides in Entra ID |
|---|---|
| OU design | **Sync scope.** Where an account lives decides whether it becomes a cloud identity. |
| UPN suffix | **Sign-in name.** A routable, verified suffix means `dana.cole@codenest.agoiabel.com`; without one, users land as `@tenant.onmicrosoft.com`. |
| Admin tiering | **Cloud attack surface.** On-premises admin accounts never sync, so a cloud compromise can't reach the domain, and the reverse. |
| Groups | **Cloud access.** Synced groups drive app assignments and licensing. |
| DNS | **Whether sync works at all.** Hybrid sync fails quietly when the domain controller can't resolve Microsoft's endpoints. |

## Architecture

![DC01 on an Azure VNet reached through Bastion, hosting corp.agoiabel.com; OU=CodeNest with Users and Groups in the sync scope and Computers, Admins, ServiceAccounts and Disabled staying in AD; Entra ID with Cloud Sync as the next phase](docs/architecture.svg)

| Decision | Choice | Why |
|---|---|---|
| Sync scope | `OU=Users` and `OU=Groups` only | Decided before building; the OU tree is designed around it |
| OU design | `CodeNest › Users (Staff, Contractors) · Computers (Laptops, Shared) · Groups · Admins · ServiceAccounts · Disabled` | Anything that must stay on-premises sits in a sibling OU, so it can't sync by accident |
| Host | Windows Server VM DC01 in Sweden Central, VNet 172.16.0.0/16, IP 172.16.0.4 | Single domain controller; production would run two |
| Access | Azure Bastion, no public RDP port | Administration without exposing 3389 |
| DNS | VNet uses DC01; DC01 forwards internet lookups to Azure DNS | Internal names and Microsoft's sign-in endpoints must both resolve |
| UPN suffixes | `codenest.agoiabel.com` (routable), `codenest.local` (non-routable test case) | Cloud sign-in names match; the non-routable suffix tests the UPN mismatch failure in Phase 2 |
| Groups | AGDLP: role groups `GG-*` → `DL-FinanceShare-Modify` → Finance share | Permissions name one group, never people |
| Helpdesk | `GG-Helpdesk`: reset password and unlock, in `OU=Users` only | No Domain Admin rights for password resets |
| Admins | Separate Tier 0 account per admin, outside sync scope, internal UPN, not delegable, Protected Users | Admin identities never reach the cloud |
| Cost | €5 budget alert, auto-shutdown at 19:00 | |

## What is built

| Step | What | Evidence |
|---|---|---|
| 1 | Design on paper: OU tree, sync scope, naming rules, group model, admin tiers | |
| 2 | Resource group, VNet, DC01 in Sweden Central, Bastion, budget alert, auto-shutdown | [quota incident](docs/img/quota-refused.png) |
| 3 | Forest `corp.agoiabel.com` (NetBIOS `CODENEST`) with integrated DNS; VNet DNS → DC01; forwarder to Azure DNS | [roles](docs/img/server-manager.png) · [ipconfig](docs/img/dc-ipconfig.png) · [DNS resolution](docs/img/dns-resolution.png) |
| 4 | OU tree, both UPN suffixes, 10 users with department, title and manager, contractor with an expiry date, AGDLP groups and the Finance share | [staff user](docs/img/new-user-staff.png) · [contractor](docs/img/new-user-contractor.png) · [copied user](docs/img/copy-user-template.png) |
| 5 | Helpdesk delegation (checked with `dsacls`), Tier 0 account `adm-t0-sara.lind`; tested: helpdesk can reset a staff password and is refused on the Tier 0 account | |
| 5 | Domain password policy: 14 characters, history 24, lockout after 5 attempts for 15 minutes; Laptops GPO with a 10-minute screen lock to show precedence | [password policy](docs/img/password-policy.png) |

Phase 1 was built in the AD management consoles. `scripts/` holds a PowerShell version of each step for a repeatable rebuild; `07` (gMSA) and `08` (fine-grained password policy) cover work outside this phase.

## Results

- [x] Sync scope designed before building: only `Users` and `Groups`
- [x] Admin, service, computer and disabled accounts in sibling OUs outside the scope
- [x] Routable UPN suffix on every user who will sync
- [x] Internal and Microsoft sign-in names both resolve from the domain controller
- [x] Share access granted to one Domain Local group, never to people
- [x] Helpdesk can reset passwords and unlock staff accounts, and nothing else
- [x] Tier 0 admin account outside sync scope, not delegable, in Protected Users
- [ ] `codenest.agoiabel.com` verified in Entra ID
- [ ] Users and groups synced; admin and service accounts confirmed absent from Entra ID
- [ ] UPN mismatch on `codenest.local` shown and corrected
- [ ] Joiner, mover and leaver followed through to Entra ID

## Next: Phase 2, the connection to Entra ID

1. **Verify** `codenest.agoiabel.com` as a custom domain in Entra ID.
2. **Install** the Entra Cloud Sync agent on DC01 and scope it to `OU=Users` and `OU=Groups` only.
3. **Sync**, then confirm the users and groups in Entra ID, and that admins and service accounts did not sync.
4. **UPN mismatch:** show how a user on the non-routable `codenest.local` suffix arrives with the wrong cloud sign-in name, and correct it.
5. **Joiner, mover and leaver:** a new hire, a department move and a leaver in AD, each followed through to Entra ID.

## Outside this phase

Group managed service accounts, fine-grained password policies, and Kerberos and LDAP hardening. They don't change what synchronises to Entra ID, so they follow later.

## Incidents and fixes

| Symptom | Root cause | Fix |
|---|---|---|
| The VM size couldn't be deployed in the first region tried | No B-series (Bsv2) vCPU quota in Australia East, and the increase request was refused | Built in Sweden Central instead |

## In production I would

- Run at least two domain controllers, in different availability zones.
- Remove the build account from Domain Admins, keep the group otherwise empty, and grant admin rights just in time.
- Do Tier 0 admin work only from dedicated admin workstations.
- Use group managed service accounts for every service, and a fine-grained password policy for admins.
- Forward the security log to a SIEM, and define the VM and network as code.

## Rebuild with the scripts

```powershell
Set-ExecutionPolicy -Scope Process Bypass -Force
Get-ChildItem C:\Lab -Recurse | Unblock-File
cd C:\Lab\hybrid-ad-entra-lab-master\scripts
.\01-Install-ADDS.ps1   # then set the VNet DNS server to 172.16.0.4 and reconnect
.\02-New-OUs.ps1; .\03-Import-Users.ps1; .\04-New-Groups.ps1
.\05-Delegate-Helpdesk.ps1; .\06-Admin-Tiering.ps1; .\08b-New-GPOs.ps1
```

Every script is safe to run twice: existing objects are skipped. Every password is prompted at run time. None are stored in this repository.
