# Lab 3. Kestrel OU design and UPN suffixes. Safe to run twice.
param(
    # kestrel.agoiabel.com = verified in Entra (users sign in with it)
    # kestrel.local        = never verifiable (used on purpose in Lab 10)
    [string[]]$UpnSuffixes = @("kestrel.agoiabel.com", "kestrel.local")
)
Import-Module ActiveDirectory
$base = (Get-ADDomain).DistinguishedName

function New-LabOU([string]$Name, [string]$Path) {
    $dn = "OU=$Name,$Path"
    try   { Get-ADOrganizationalUnit -Identity $dn -ErrorAction Stop | Out-Null; "exists   $dn" }
    catch { New-ADOrganizationalUnit -Name $Name -Path $Path; "created  $dn" }
}

New-LabOU "Kestrel" $base
$k = "OU=Kestrel,$base"
foreach ($ou in "Users", "Groups", "Admins", "ServiceAccounts", "Computers", "Disabled") { New-LabOU $ou $k }
foreach ($dept in "Engineering", "Finance", "IT") { New-LabOU $dept "OU=Users,$k" }

$forest = Get-ADForest
foreach ($s in $UpnSuffixes) {
    if ($forest.UPNSuffixes -notcontains $s) {
        Set-ADForest -Identity $forest.Name -UPNSuffixes @{ Add = $s }
        "added UPN suffix $s"
    }
}
