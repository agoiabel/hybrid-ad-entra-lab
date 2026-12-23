# Lab 3. Create CodeNest people from data\users.csv (FirstName,LastName,Department,Title,Type,EndDate).
# Staff go to Users\Staff; contractors to Users\Contractors with an expiry date.
# Departments are NOT OUs: they're an attribute here and a group in 04-New-Groups.
# Safe to run twice: existing users are skipped, so it is also your joiner script.
param(
    [string]$CsvPath   = "$PSScriptRoot\..\data\users.csv",
    [string]$UpnSuffix = "codenest.agoiabel.com"
)
Import-Module ActiveDirectory
$base = (Get-ADDomain).DistinguishedName
$password = Read-Host -AsSecureString "Initial password for new users (lab only)"

foreach ($row in Import-Csv $CsvPath) {
    $sam = ("{0}.{1}" -f $row.FirstName, $row.LastName).ToLower()
    if (Get-ADUser -Filter "SamAccountName -eq '$sam'") { "exists  $sam"; continue }
    $ou = if ($row.Type -eq "Contractor") { "Contractors" } else { "Staff" }
    $user = @{
        Name              = "$($row.FirstName) $($row.LastName)"
        DisplayName       = "$($row.FirstName) $($row.LastName)"
        GivenName         = $row.FirstName
        Surname           = $row.LastName
        SamAccountName    = $sam
        UserPrincipalName = "$sam@$UpnSuffix"
        EmailAddress      = "$sam@$UpnSuffix"
        Department        = $row.Department
        Title             = $row.Title
        Company           = "CodeNest"
        Path              = "OU=$ou,OU=Users,OU=CodeNest,$base"
        AccountPassword   = $password
        Enabled           = $true
    }
    if ($row.EndDate) { $user.AccountExpirationDate = ([datetime]$row.EndDate).AddDays(1) }
    New-ADUser @user
    "created $sam -> $($user.Path)"
}
