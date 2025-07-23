<#
.SYNOPSIS
    Skrypt do konfiguracji autostartu
.DESCRIPTION
    Skrypt umożliwia użytkownikowi wprowadzenie wymaganych danych do połączenia z Jira, 
    takich jak domena, adres email i token API. Po wprowadzeniu danych, skrypt wyświetla podsumowanie 
    i zapisuje konfigurację do pliku JSON, z wyjątkiem tokena API ze względów bezpieczeństwa.
    Ponadto pozwala wybrać ścieżkę, w którym zapisywane są projekty i repozytoria GIT.
.INPUTS
    JiraDomain, JiraEmail, JiraToken, CodeBasePath
.OUTPUTS
  Zapisuje konfigurację do pliku JSON, z wyjątkiem tokena API.
.NOTES
  Version:        1.0
  Author:         Aleksander Kret
  Creation Date:  23.07.2025
  Purpose/Change: Konfiguracja autostartu
#>

$ErrorActionPreference = "Stop"
$ScriptVersion = "1.0"

#załaduj zmienne z pliku
$ConfigFilePath = "$PSScriptRoot\config.ps1"

. "$PSScriptRoot\jira-api.ps1"


# Funkcja sprawdzająca czy plik konfiguracyjny istnieje
function Test-ConfigFile {
    param (
        [string]$ConfigFilePath
    )
    

    if (Test-Path -Path $ConfigFilePath) {
        Write-Host "Plik konfiguracyjny istnieje: $ConfigFilePath" -ForegroundColor Yellow
        return $true
    } else {
        Write-Host "Plik konfiguracyjny nie istnieje. Utworzę nowy plik." -ForegroundColor Green
        return $false
    }
}

function Read-HostWithEsc {
    param(
        [string]$Prompt,
        [switch]$AsSecureString
    )
    
    Write-Host $Prompt -NoNewline
    Write-Host " (naciśnij Esc aby wyjść): " -ForegroundColor Gray -NoNewline
    
    $inputBuffer = ""  # Inicjalizacja zmiennej
    
    do {
        $key = [Console]::ReadKey($true)
        
        switch ($key.Key) {
            'Escape' {
                Write-Host "`n❌ Anulowano przez ESC"
                exit 0
            }
            'Enter' {
                Write-Host ""
                return $inputBuffer
            }
            'Backspace' {
                if ($inputBuffer.Length -gt 0) {
                    $inputBuffer = $inputBuffer.Substring(0, $inputBuffer.Length - 1)
                    [System.Console]::Write("`b `b")
                }
            }
            default {
                if ($key.KeyChar -match '[^\x00-\x1F]') {
                    $inputBuffer += $key.KeyChar
                    if ($AsSecureString) {
                        Write-Host -NoNewline "*"
                    } else {
                        Write-Host -NoNewline $key.KeyChar
                    }
                }
            }
        }
    } while ($true)
}
    
function Show-Welcome {
    Write-Host "=== Konfiguracja EasyDevRun ===" -ForegroundColor White
}

function Get-Credentials {
    do {
        $JiraDomain = Read-HostWithEsc "Podaj domenę Jira (np. twoja-firma.atlassian.net)"
        
        if (-not [string]::IsNullOrWhiteSpace($JiraDomain)) {

            if ($JiraDomain -match '^[a-zA-Z0-9]([a-zA-Z0-9\-]{0,61}[a-zA-Z0-9])?\.atlassian\.net$') {
                break
            } else {
                Write-Host "Niepoprawna domena. Wprowadź proszę domenę w formacie: nazwa.atlassian.net" -ForegroundColor Red
            }
        }
    } while ($true)

    do {
        $JiraEmail = Read-HostWithEsc "Podaj adres email"
        
        if (-not [string]::IsNullOrWhiteSpace($JiraEmail)) {

            if ($JiraEmail -match '^[a-zA-Z0-9._%+-]+@[a-zA-Z0-9.-]+\.[a-zA-Z]{2,}$') {
                break
            } else {
                Write-Host "Niepoprawny adres email. Wprowadź proszę prawidłowy adres." -ForegroundColor Red
            }

            
        }
    } while ($true)

    do {
        $JiraToken = Read-HostWithEsc "Podaj token API Jira" 
    } while ([string]::IsNullOrWhiteSpace($JiraToken))

    return @{
        Domain = $JiraDomain
        Email = $JiraEmail
        Token = $JiraToken
    }
}



function Save-JiraToken {
    param(
        [string]$JiraDomain,
        [string]$JiraEmail,
        [string]$JiraToken
    )
    
    try {
        $targetName = "EasyDevRun_Jira_$JiraDomain"
        
        # Zapisz token w Windows Credential Manager
        cmdkey /generic:$targetName /user:$JiraEmail /pass:$JiraToken | Out-Null
        
        Write-Host "✅ Token został bezpiecznie zapisany w Windows Credential Manager" -ForegroundColor Green
        return $true
    }
    catch {
        Write-Host "❌ Błąd podczas zapisywania tokena: $($_.Exception.Message)" -ForegroundColor Red
        return $false
    }
}

function Get-JiraToken {
    param(
        [string]$JiraDomain,
        [string]$JiraEmail
    )
    
    try {
        $targetName = "EasyDevRun_Jira_$JiraDomain"
        
        # Pobierz token z Windows Credential Manager
        $credential = Get-StoredCredential -Target $targetName
        if ($credential) {
            return $credential.Password
        }
        
        return $null
    }
    catch {
        Write-Host "⚠️ Nie można odczytać tokena z Credential Manager" -ForegroundColor Yellow
        return $null
    }
}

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

function Get-ReposPath {
    $DefaultPath = Join-Path -Path $env:USERPROFILE -ChildPath "source\repos"

    do {
        $reposPath = Read-HostWithEsc "Podaj ścieżkę do repozytoriów (domyślnie: $DefaultPath)"
        
        if (-not [string]::IsNullOrWhiteSpace($reposPath)) {
            if (Test-Path -Path $reposPath) {
                return $reposPath
            } else {
                Write-Host "Ścieżka nie istnieje. Proszę podać poprawną ścieżkę." -ForegroundColor Red
            }
        } else {
            return $DefaultPath
        }
    } while ($true)
}

function New-ConfigFile {
    param(
        [string]$ConfigFilePath,
        [string]$ConfigFileName
    )
    
    $config = @{
    JiraDomain = $jiraCredentials.Domain
    JiraEmail = $jiraCredentials.Email
    CodeBasePath = $reposPath
    }
    
    $configFileContent = @"
    {
        "JiraDomain" "$($config.JiraDomain)",
        "JiraEmail": "$($config.JiraEmail)",
        "CodeBasePath": "$($config.CodeBasePath)"
    }
"@
    
        

    $configFileContent | Out-File -FilePath $ConfigFile -Encoding UTF8
    Write-Host "Konfiguracja została zapisana do pliku: $ConfigFile" -ForegroundColor Green
    Write-Host "Ścieżka do repozytoriów: $reposPath" -ForegroundColor Cyan
    Write-Host "Dane logowania do Jira zostały zapisane w pamięci sesji." -ForegroundColor Cyan
    Write-Host "Pamiętaj, aby nie udostępniać pliku konfiguracyjnego, ponieważ zawiera on dane logowania." -ForegroundColor Yellow
}

$configFileExists = Test-ConfigFile -ConfigFilePath $ConfigFilePath -ConfigFileName $ConfigFileName

if ($configFileExists) {
    . "$PSScriptRoot\autostart.ps1"
    exit 0      
}

do {
    Show-Welcome

    Start-Sleep -Seconds 1

    # Pobierz dane logowania od użytkownika
    $jiraCredentials = Get-Credentials

    # Testuj połączenie z Jira używając pobranych danych
    $isAuthenticated = Test-JiraConnection -JiraDomain $jiraCredentials.Domain -JiraEmail $jiraCredentials.Email -JiraToken $jiraCredentials.Token

    if ($isAuthenticated -eq $true) {
        Write-Host "Połączenie z Jira jest aktywne." -ForegroundColor Green
        Save-JiraToken -JiraDomain $jiraCredentials.Domain -JiraEmail $jiraCredentials.Email -JiraToken $jiraCredentials.Token
    } else {
        Write-Host "Nie udało się nawiązać połączenia z Jira. Spróbuj ponownie." -ForegroundColor Red
    }
} while ($isAuthenticated -ne $true)

$reposPath = Get-ReposPath

New-ConfigFile -ConfigFilePath $ConfigFilePath -ConfigFileName $ConfigFileName