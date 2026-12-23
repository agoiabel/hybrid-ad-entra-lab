# Lab 10. Mover: new department = new attributes and new group. The OU doesn't change:
# departments are groups, not OUs. Entra follows on the next sync.
param(
    [Parameter(Mandatory)][string]$User,
    [Parameter(Mandatory)][ValidateSet("Engineering", "Sales", "Finance", "IT")][string]$ToDepartment,
    [string]$Title
)
Import-Module ActiveDirectory
$u = Get-ADUser $User -Properties Department
$from = $u.Department

$change = @{ Department = $ToDepartment }
if ($Title) { $change.Title = $Title }
Set-ADUser $User @change

if ($from -and $from -ne $ToDepartment) {
    Remove-ADGroupMember "GG-$from" -Members $User -Confirm:$false -ErrorAction SilentlyContinue
}
Add-ADGroupMember "GG-$ToDepartment" -Members $User
"$User moved: $from -> $ToDepartment (OU unchanged: $($u.DistinguishedName))"
