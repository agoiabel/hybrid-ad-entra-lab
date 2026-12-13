# Lab 10. Mover: new department = new attributes, new OU, new group. Entra follows on the next sync.
param(
    [Parameter(Mandatory)][string]$User,
    [Parameter(Mandatory)][ValidateSet("Engineering", "Finance", "IT")][string]$ToDepartment,
    [string]$Title
)
Import-Module ActiveDirectory
$base = (Get-ADDomain).DistinguishedName
$u    = Get-ADUser $User -Properties Department
$from = $u.Department

$change = @{ Department = $ToDepartment }
if ($Title) { $change.Title = $Title }
Set-ADUser $User @change
Move-ADObject $u.DistinguishedName -TargetPath "OU=$ToDepartment,OU=Users,OU=Kestrel,$base"

if ($from -and $from -ne $ToDepartment) {
    Remove-ADGroupMember "GG-$from" -Members $User -Confirm:$false -ErrorAction SilentlyContinue
}
Add-ADGroupMember "GG-$ToDepartment" -Members $User
"$User moved: $from -> $ToDepartment"
