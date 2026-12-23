#Requires -RunAsAdministrator
# Lab 5.2. Your own GPOs: new PCs land in an OU, a baseline on the parent, stricter rules on the children.
# Safe to run twice: a GPO you already made by hand (same name) is reused.
Import-Module ActiveDirectory, GroupPolicy
$k   = "OU=CodeNest,$((Get-ADDomain).DistinguishedName)"
$sys = "HKLM\Software\Microsoft\Windows\CurrentVersion\Policies\System"

# 1. New computers land in CodeNest\Computers\Laptops, not the built-in container (where no OU GPO applies).
redircmp "OU=Laptops,OU=Computers,$k" | Out-Null

function New-LinkedGpo([string]$Name, [string]$Target, [string]$Comment) {
    if (-not (Get-GPO -Name $Name -ErrorAction SilentlyContinue)) { New-GPO -Name $Name -Comment $Comment | Out-Null; "created GPO $Name" }
    else { "exists  GPO $Name" }
    if (-not ((Get-GPInheritance -Target $Target).GpoLinks | Where-Object DisplayName -eq $Name)) {
        New-GPLink -Name $Name -Target $Target | Out-Null; "linked  $Name -> $Target"
    }
}

# 2. Baseline on the parent: every CodeNest PC locks after 15 minutes idle.
New-LinkedGpo "GPO-Computers-Baseline" "OU=Computers,$k" "Every CodeNest PC"
Set-GPRegistryValue -Name "GPO-Computers-Baseline" -Key $sys -ValueName "InactivityTimeoutSecs" -Type DWord -Value 900 | Out-Null

# 3. Laptops: 10 minutes. Linked closer to the laptops, so it wins over the baseline.
New-LinkedGpo "GPO-Laptops-Security" "OU=Laptops,OU=Computers,$k" "CodeNest laptops"
Set-GPRegistryValue -Name "GPO-Laptops-Security" -Key $sys -ValueName "InactivityTimeoutSecs" -Type DWord -Value 600 | Out-Null

# 4. Shared PCs: 5 minutes, loopback Replace, and no Control Panel or Settings for whoever signs in.
New-LinkedGpo "GPO-Shared-Lockdown" "OU=Shared,OU=Computers,$k" "Shared front-desk PCs"
Set-GPRegistryValue -Name "GPO-Shared-Lockdown" -Key $sys -ValueName "InactivityTimeoutSecs" -Type DWord -Value 300 | Out-Null
Set-GPRegistryValue -Name "GPO-Shared-Lockdown" -Key "HKLM\Software\Policies\Microsoft\Windows\System" -ValueName "UserPolicyMode" -Type DWord -Value 2 | Out-Null
Set-GPRegistryValue -Name "GPO-Shared-Lockdown" -Key "HKCU\Software\Microsoft\Windows\CurrentVersion\Policies\Explorer" -ValueName "NoControlPanel" -Type DWord -Value 1 | Out-Null

# 5. Two computer accounts, to see where they land and what they would get.
foreach ($pc in "LT-001", "SH-001") { if (-not (Get-ADComputer -Filter "Name -eq '$pc'")) { New-ADComputer -Name $pc } }
$sh = Get-ADComputer SH-001
if ($sh.DistinguishedName -notlike "*OU=Shared,*") { Move-ADObject $sh.DistinguishedName -TargetPath "OU=Shared,OU=Computers,$k" }

"`nWhere the PCs are:"
Get-ADComputer -Filter "Name -like 'LT-*' -or Name -like 'SH-*'" | Select-Object Name, DistinguishedName | Format-Table -AutoSize
foreach ($t in "OU=Laptops,OU=Computers,$k", "OU=Shared,OU=Computers,$k") {
    "GPOs a computer in $t gets (Order 1 is applied last and wins a conflict):"
    (Get-GPInheritance -Target $t).InheritedGpoLinks | Select-Object Order, DisplayName | Format-Table -AutoSize
}
