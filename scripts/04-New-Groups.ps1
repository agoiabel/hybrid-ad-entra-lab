# Lab 3. Groups the AGDLP way:
# Accounts go into Global groups, Global groups go into Domain Local groups, Permissions go on the Domain Local group.
Import-Module ActiveDirectory
$domain = Get-ADDomain
$base   = $domain.DistinguishedName
$nb     = $domain.NetBIOSName
$path   = "OU=Groups,OU=Kestrel,$base"

$groups = [ordered]@{
    "GG-Engineering"         = "Global"
    "GG-Finance"             = "Global"
    "GG-IT"                  = "Global"
    "GG-Helpdesk"            = "Global"
    "DL-FinanceShare-Modify" = "DomainLocal"
}
foreach ($name in $groups.Keys) {
    if (-not (Get-ADGroup -Filter "Name -eq '$name'")) {
        New-ADGroup -Name $name -GroupScope $groups[$name] -GroupCategory Security -Path $path
        "created  $name ($($groups[$name]))"
    }
}

# A -> G: people into their department's Global group
foreach ($dept in "Engineering", "Finance", "IT") {
    $members = Get-ADUser -SearchBase "OU=$dept,OU=Users,OU=Kestrel,$base" -Filter *
    if ($members) { Add-ADGroupMember -Identity "GG-$dept" -Members $members }
}
Add-ADGroupMember -Identity "GG-Helpdesk" -Members "tom.berg"

# G -> DL: the Global group goes inside the Domain Local group
Add-ADGroupMember -Identity "DL-FinanceShare-Modify" -Members "GG-Finance"

# DL -> P: only the Domain Local group gets the permission
$folder = "C:\Shares\Finance"
New-Item -ItemType Directory -Path $folder -Force | Out-Null
icacls $folder /grant "$nb\DL-FinanceShare-Modify:(OI)(CI)M" | Out-Null
if (-not (Get-SmbShare -Name "Finance" -ErrorAction SilentlyContinue)) {
    New-SmbShare -Name "Finance" -Path $folder -ChangeAccess "$nb\DL-FinanceShare-Modify" | Out-Null
}
"DL-FinanceShare-Modify contains:"
Get-ADGroupMember "DL-FinanceShare-Modify" | Select-Object Name, objectClass
