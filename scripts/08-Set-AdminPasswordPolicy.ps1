# Lab 5. A stricter password policy for Tier 0 admins (fine-grained), then a GPO report for the repo.
# The domain-wide policy is set in the Default Domain Policy GPO (Lab 5, step 1), not here.
Import-Module ActiveDirectory, GroupPolicy

if (-not (Get-ADFineGrainedPasswordPolicy -Filter "Name -eq 'PSO-Tier0-Admins'")) {
    New-ADFineGrainedPasswordPolicy -Name "PSO-Tier0-Admins" -Precedence 10 `
        -MinPasswordLength 20 -ComplexityEnabled $true -PasswordHistoryCount 24 `
        -MinPasswordAge "1.00:00:00" -MaxPasswordAge "180.00:00:00" -ReversibleEncryptionEnabled $false `
        -LockoutThreshold 3 -LockoutDuration "00:30:00" -LockoutObservationWindow "00:30:00"
}
Add-ADFineGrainedPasswordPolicySubject -Identity "PSO-Tier0-Admins" -Subjects "Domain Admins"

"Domain policy:";       Get-ADDefaultDomainPasswordPolicy | Select-Object MinPasswordLength, LockoutThreshold, LockoutDuration
"adm-t0-sara.lind gets:"; Get-ADUserResultantPasswordPolicy -Identity "adm-t0-sara.lind" | Select-Object Name, MinPasswordLength, LockoutThreshold
"dana.cole gets (empty = domain policy):"; Get-ADUserResultantPasswordPolicy -Identity "dana.cole"

$reports = "$PSScriptRoot\..\reports"
New-Item -ItemType Directory -Force $reports | Out-Null
Get-GPOReport -All -ReportType Html -Path "$reports\gpo-report.html"
"GPO report written to $reports\gpo-report.html"
