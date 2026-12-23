# Lab 10. Leaver: disable first (Entra blocks sign-in), strip groups, then optionally move out of sync scope.
param(
    [Parameter(Mandatory)][string]$User,
    [switch]$MoveToDisabledOU
)
Import-Module ActiveDirectory
$base = (Get-ADDomain).DistinguishedName

Disable-ADAccount $User
Set-ADUser $User -Description ("Leaver {0:yyyy-MM-dd} by {1}" -f (Get-Date), $env:USERNAME)
Get-ADPrincipalGroupMembership $User | Where-Object Name -ne "Domain Users" |
    ForEach-Object { Remove-ADGroupMember $_ -Members $User -Confirm:$false }

if ($MoveToDisabledOU) {
    Move-ADObject (Get-ADUser $User).DistinguishedName -TargetPath "OU=Disabled,OU=CodeNest,$base"
}
Get-ADUser $User -Properties Description | Select-Object SamAccountName, Enabled, DistinguishedName, Description
