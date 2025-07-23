function Get-StoredCredential {
    param([string]$Target)
    
    try {
        $cred = New-Object -TypeName System.Management.Automation.PSCredential -ArgumentList "dummy", (ConvertTo-SecureString -String (cmdkey /list:$Target 2>$null | Select-String "Password" | ForEach-Object { $_.ToString().Split(":")[1].Trim() }) -AsPlainText -Force)
        return $cred
    }
    catch {
        return $null
    }
}