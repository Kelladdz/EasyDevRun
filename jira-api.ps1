function Test-JiraConnection {
    [CmdletBinding()]
    [OutputType([bool])]
    param (
        [Parameter(Mandatory)]
        [ValidateNotNullOrEmpty()]
        [ValidatePattern('^[a-zA-Z0-9]([a-zA-Z0-9\-]{0,61}[a-zA-Z0-9])?\.atlassian\.net$')]
        [string]$JiraDomain,
        
        
        [Parameter(Mandatory)]
        [ValidateNotNullOrEmpty()]
        [ValidatePattern('^[a-zA-Z0-9._%+-]+@[a-zA-Z0-9.-]+\.[a-zA-Z]{2,}$')]
        [string]$JiraEmail,

        [Parameter(Mandatory)]
        [ValidateNotNullOrEmpty()]
        [string]$JiraToken
    )

    try {
        Write-Host "Testowanie po³¹czenia z Jira..." -ForegroundColor Yellow
        
        $jiraUrl = "https://$JiraDomain/rest/api/3/myself"

        $credentials = "${JiraEmail}:${JiraToken}"
        $bytes = [System.Text.Encoding]::UTF8.GetBytes($credentials)
        $encodedCredentials = [Convert]::ToBase64String($bytes)

                $preview = $encodedCredentials.Substring(0, [Math]::Min(10, $encodedCredentials.Length)) + 
                  "..." + 
                  $encodedCredentials.Substring([Math]::Max(0, $encodedCredentials.Length - 10))
        Write-Host "Encoded preview: $preview" -ForegroundColor Gray
        

        $headers = @{
            "Authorization" = "Basic $encodedCredentials"
            "Accept" = "application/json"
            "Content-Type" = "application/json"
        }
        
        $response = Invoke-RestMethod -Uri $jiraUrl -Method Get -Headers $headers -ErrorAction Stop
        
        if ($response) {
            Write-Host "? Po³¹czenie z Jira zosta³o pomyœlnie nawi¹zane!" -ForegroundColor Green
            Write-Host $response -ForegroundColor Cyan
            return $true
        }
    }
    catch {
        Write-Host "? B³¹d podczas ³¹czenia z Jira: $($_.Exception.Message)" -ForegroundColor Red
        return $false
    }
}