#Requires -RunAsAdministrator
# Lab 2. Promote DC01 to the first domain controller of a new forest.
# The server restarts at the end. Reconnect after ~5 minutes as KESTREL\kadmin.
param(
    [string]$DomainName  = "corp.agoiabel.com",
    [string]$NetbiosName = "KESTREL"
)
Install-WindowsFeature AD-Domain-Services, DNS -IncludeManagementTools

$dsrm = Read-Host -AsSecureString "Directory Services Restore Mode (DSRM) password"
Install-ADDSForest -DomainName $DomainName -DomainNetbiosName $NetbiosName `
    -InstallDns -ForestMode WinThreshold -DomainMode WinThreshold `
    -SafeModeAdministratorPassword $dsrm -Force
