# Lab 11. The AD security events an IAM team watches (and that Project 3 sends to Sentinel).
param([int]$Hours = 24)
$names = @{
    4720 = "User created";        4722 = "User enabled";       4725 = "User disabled"
    4728 = "Added to global group"; 4732 = "Added to domain local group"
    4740 = "Account locked out";  4625 = "Failed sign-in";     4771 = "Kerberos pre-auth failed"
}
Get-WinEvent -FilterHashtable @{ LogName = "Security"; Id = [int[]]$names.Keys; StartTime = (Get-Date).AddHours(-$Hours) } -ErrorAction SilentlyContinue |
    ForEach-Object {
        $d = @{}
        ([xml]$_.ToXml()).Event.EventData.Data | ForEach-Object { $d[$_.Name] = $_.'#text' }
        [pscustomobject]@{
            Time   = $_.TimeCreated
            Id     = $_.Id
            Event  = $names[$_.Id]
            Target = $d["TargetUserName"]
            Member = $d["MemberName"]
            By     = $d["SubjectUserName"]
        }
    } | Format-Table -AutoSize
