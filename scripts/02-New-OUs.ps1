# Lab 3. CodeNest OU design (decided in section K) and UPN suffixes. Safe to run twice.
param(
    # codenest.agoiabel.com = verified in Entra (users sign in with it)
    # codenest.local        = never verifiable (used on purpose in Lab 10)
    [string[]]$UpnSuffixes = @("codenest.agoiabel.com", "codenest.local")
)
Import-Module ActiveDirectory
$base = (Get-ADDomain).DistinguishedName

function New-LabOU([string]$Name, [string]$Path) {
    $dn = "OU=$Name,$Path"
    try { Get-ADOrganizationalUnit -Identity $dn -ErrorAction Stop | Out-Null; "exists  $dn" }
    catch { New-ADOrganizationalUnit -Name $Name -Path $Path; "created $dn" }
}

New-LabOU "CodeNest" $base
$k = "OU=CodeNest,$base"
foreach ($ou in "Users", "Computers", "Groups", "Admins", "ServiceAccounts", "Disabled") { New-LabOU $ou $k }
foreach ($ou in "Staff", "Contractors") { New-LabOU $ou "OU=Users,$k" }      # lifecycle differs
foreach ($ou in "Laptops", "Shared")   { New-LabOU $ou "OU=Computers,$k" }  # rules differ

$forest = Get-ADForest
foreach ($sfx in $UpnSuffixes) {
    if ($forest.UPNSuffixes -notcontains $sfx) {
        Set-ADForest -Identity $forest.Name -UPNSuffixes @{ Add = $sfx }
        "added UPN suffix $sfx"
    } else { "exists  UPN suffix $sfx" }
}
