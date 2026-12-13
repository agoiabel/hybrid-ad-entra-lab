# Lab 3. Create Kestrel staff from data\users.csv (FirstName,LastName,Department,Title).
# Safe to run twice: existing users are skipped, so it is also your joiner script.
param(
    [string]$CsvPath   = "$PSScriptRoot\..\data\users.csv",
    [string]$UpnSuffix = "kestrel.agoiabel.com"
)
Import-Module ActiveDirectory
$base     = (Get-ADDomain).DistinguishedName
$password = Read-Host -AsSecureString "Initial password for new users (lab only)"

foreach ($row in Import-Csv $CsvPath) {
    $sam = ("{0}.{1}" -f $row.FirstName, $row.LastName).ToLower()
    if (Get-ADUser -Filter "SamAccountName -eq '$sam'") { "exists   $sam"; continue }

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
        Company           = "Kestrel"
        Path              = "OU=$($row.Department),OU=Users,OU=Kestrel,$base"
        AccountPassword   = $password
        Enabled           = $true
    }
    New-ADUser @user
    "created  $sam -> $($user.Path)"
}
