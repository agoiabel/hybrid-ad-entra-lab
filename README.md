# Hybrid identity: on-prem Active Directory synced to Microsoft Entra ID

> Portfolio project 2 · Agoi Abel · built December 2026

## Problem
<!-- 3 sentences from the client brief: Kestrel had separate AD and cloud accounts (two passwords),
leavers stayed active in Microsoft 365, and helpdesk staff were Domain Admins "to reset passwords". -->

## Architecture
![Architecture](docs/architecture.svg)

| Decision | Choice | Why |
|---|---|---|
| Sync engine | Microsoft Entra Cloud Sync | <!-- your words --> |
| Sign-in | Password hash sync | <!-- your words --> |
| Scope | OU=Users, OU=Groups only | <!-- your words --> |
| Agent host OS | Windows Server 2022 | <!-- your words --> |

## What I built
| Lab | What | Evidence |
|---|---|---|
| 1–2 | DC01 in Azure, forest corp.agoiabel.com | ![](docs/img/p2-02-domain-ready.png) |
| 3 | OUs, users from CSV, AGDLP groups | ![](docs/img/p2-04-agdlp.png) |
| 4 | Helpdesk delegation, Tier 0 admin | ![](docs/img/p2-05-helpdesk-delegation.png) |
| … | … | … |

## Results
- [ ] AD is the source of authority for staff
- [ ] One password: AD password works in Entra
- [ ] Leaver disabled in AD is blocked in Entra within minutes
- [ ] Admin and service accounts never leave AD
- [ ] Helpdesk can reset passwords and nothing else
- [ ] Stale-account report from one command
- [ ] Domain rebuildable from this repo

## In production I would
<!-- two agents on dedicated Tier 0 servers; Domain Admins empty with just-in-time access; LDAPS;
Seamless SSO; a UPN audit before go-live; the VM as code; alerts on provisioning-log errors -->

## Rebuild
1. Azure portal: VM per Lab 1 (Windows Server 2022, Sweden Central, B2ls_v2, static 172.16.0.4, Bastion Developer).
2. `scripts/01-Install-ADDS.ps1`, then set the VNet DNS to 172.16.0.4.
3. `02` → `07` in order; Default Domain Policy settings in GPMC; then `08`.
4. Entra: verify the domain, install the Cloud Sync agent, configure scope + PHS.
5. `09-Get-StaleAccounts.ps1`, `10-Get-AuditEvents.ps1`.

All passwords are prompted at run time. None are stored in this repo.
