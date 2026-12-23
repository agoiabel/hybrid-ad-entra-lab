# Lab 11. Stale-account report: one command, CSV for the auditors, table on screen.
param(
    [int]$DaysInactive = 90,
    [string]$OutFile   = "$PSScriptRoot\..\reports\stale-accounts.csv"
)
Import-Module ActiveDirectory
$cutoff = (Get-Date).AddDays(-$DaysInactive)
$base   = (Get-ADDomain).DistinguishedName
$props  = "LastLogonDate", "PasswordNeverExpires", "PasswordLastSet", "WhenCreated", "Enabled"

$rows = foreach ($u in Get-ADUser -SearchBase "OU=CodeNest,$base" -Filter * -Properties $props) {
    $why = @()
    if ($u.Enabled -and $u.LastLogonDate -and $u.LastLogonDate -lt $cutoff)     { $why += "No sign-in for $DaysInactive+ days" }
    if ($u.Enabled -and -not $u.LastLogonDate -and $u.WhenCreated -lt $cutoff)  { $why += "Never signed in" }
    if ($u.PasswordNeverExpires)                                                { $why += "Password never expires" }
    if (-not $u.Enabled -and $u.DistinguishedName -notlike "*OU=Disabled,*")    { $why += "Disabled but not in Disabled OU" }
    if ($why) {
        [pscustomobject]@{
            User            = $u.SamAccountName
            Enabled         = $u.Enabled
            LastLogon       = $u.LastLogonDate
            PasswordLastSet = $u.PasswordLastSet
            OU              = ($u.DistinguishedName -split ",", 2)[1]
            Findings        = $why -join "; "
        }
    }
}
New-Item -ItemType Directory -Force (Split-Path $OutFile) | Out-Null
$rows | Sort-Object User | Export-Csv $OutFile -NoTypeInformation
$rows | Sort-Object User | Format-Table User, Enabled, LastLogon, Findings -AutoSize
"{0} findings. CSV: {1}" -f @($rows).Count, (Resolve-Path $OutFile)
