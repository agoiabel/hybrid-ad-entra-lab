# Lab 4. Tier 0: a separate admin account that is never synced, in Protected Users, never delegated.
param([string]$Person = "sara.lind")
Import-Module ActiveDirectory
$domain = Get-ADDomain
$admin  = "adm-t0-$Person"

if (-not (Get-ADUser -Filter "SamAccountName -eq '$admin'")) {
    $pw = Read-Host -AsSecureString "Password for $admin (20+ characters)"
    New-ADUser -Name $admin -SamAccountName $admin -UserPrincipalName "$admin@$($domain.DNSRoot)" `
        -Path "OU=Admins,OU=CodeNest,$($domain.DistinguishedName)" -AccountPassword $pw -Enabled $true `
        -Description "Tier 0 admin account for $Person. Admin work only: no email, no browsing."
}
Set-ADUser $admin -AccountNotDelegated $true
Add-ADGroupMember "Domain Admins"   -Members $admin
Add-ADGroupMember "Protected Users" -Members $admin

"Domain Admins:";              Get-ADGroupMember "Domain Admins"   | Select-Object -ExpandProperty SamAccountName
"Protected Users:";            Get-ADGroupMember "Protected Users" | Select-Object -ExpandProperty SamAccountName
"$Person (day-to-day) is in:"; Get-ADPrincipalGroupMembership $Person | Select-Object -ExpandProperty Name
