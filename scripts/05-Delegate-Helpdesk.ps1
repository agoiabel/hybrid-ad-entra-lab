# Lab 4. Helpdesk can reset passwords and unlock staff accounts (OU=Users) and nothing else.
Import-Module ActiveDirectory
$domain = Get-ADDomain
$ou     = "OU=Users,OU=CodeNest,$($domain.DistinguishedName)"
$who    = "$($domain.NetBIOSName)\GG-Helpdesk"

dsacls $ou /I:S /G "${who}:CA;Reset Password;user" | Out-Null   # the Reset Password right
dsacls $ou /I:S /G "${who}:RPWP;pwdLastSet;user"  | Out-Null   # "must change password at next sign-in"
dsacls $ou /I:S /G "${who}:RPWP;lockoutTime;user" | Out-Null   # unlock

"Delegated on $ou :"
dsacls $ou | Select-String "GG-Helpdesk"
