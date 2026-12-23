# Lab 6. A gMSA (AD owns and rotates the password) next to the old way (a password that never expires).
Import-Module ActiveDirectory
$domain = Get-ADDomain
$path   = "OU=ServiceAccounts,OU=CodeNest,$($domain.DistinguishedName)"

# The KDS root key lets domain controllers generate gMSA passwords.
# Back-dating it is a single-DC lab shortcut; in production you create it and wait for replication.
if (-not (Get-KdsRootKey)) { Add-KdsRootKey -EffectiveTime ((Get-Date).AddHours(-10)) | Out-Null }

if (-not (Get-ADServiceAccount -Filter "Name -eq 'gmsa-report'")) {
    New-ADServiceAccount -Name "gmsa-report" -DNSHostName "gmsa-report.$($domain.DNSRoot)" `
        -PrincipalsAllowedToRetrieveManagedPassword "$env:COMPUTERNAME$" -Path $path
}
Install-ADServiceAccount -Identity "gmsa-report"
"Test-ADServiceAccount gmsa-report: $(Test-ADServiceAccount -Identity 'gmsa-report')"

# The old way, for contrast (the stale-account report in Lab 11 should flag it)
if (-not (Get-ADUser -Filter "SamAccountName -eq 'svc-legacy-backup'")) {
    $pw = Read-Host -AsSecureString "Password for svc-legacy-backup"
    New-ADUser -Name "svc-legacy-backup" -SamAccountName "svc-legacy-backup" -Path $path `
        -AccountPassword $pw -Enabled $true -PasswordNeverExpires $true `
        -Description "Old backup job with a hand-set password. Replace with a gMSA."
}
Get-ADServiceAccount "gmsa-report" -Properties PrincipalsAllowedToRetrieveManagedPassword, msDS-ManagedPasswordInterval |
    Select-Object Name, PrincipalsAllowedToRetrieveManagedPassword, msDS-ManagedPasswordInterval
