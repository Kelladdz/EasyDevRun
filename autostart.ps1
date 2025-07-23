# Skrypt do pobierania zadań z Jira API
# Wymagane zmienne środowiskowe:
# JIRA_DOMAIN - domena Jira (np. yourcompany.atlassian.net)
# JIRA_EMAIL - twój email w Jira
# JIRA_TOKEN - Personal Access Token z Jira
. "$PSScriptRoot\consts.ps1"
. "$PSScriptRoot\helpers.ps1"

function Get-JiraToken {
    param(
        [string]$JiraDomain,
        [string]$JiraEmail
    )

    try {
        $targetName = "EasyDevRun_Jira_$JiraDomain"
        
        $credential = Get-StoredCredential -Target $targetName
        if ($credential) {
            return $credential.Password
        }
        
        return $null
    }
    catch {
        Write-Host "?? Nie mo�na odczyta� tokena z Credential Manager" -ForegroundColor Yellow
        return $null
    }
}

# try {
#     Write-Host "Řączenie z Jira: $JiraDomain" -ForegroundColor Cyan
    
#     # Przygotowanie autoryzacji (Basic Auth z tokenem)
#     $credentials = "$JiraEmail`:$JiraToken"
#     $encodedCredentials = [Convert]::ToBase64String([Text.Encoding]::ASCII.GetBytes($credentials))
    
#     # Nagłówki HTTP
#     $headers = @{
#         "Authorization" = "Basic $encodedCredentials"
#         "Accept" = "application/json"
#         "Content-Type" = "application/json"
#     }
    
#     # JQL zapytanie - tylko zadania w toku przypisane do aktualnego użytkownika, bez "Spotkania"
#     $jql = "assignee = currentUser() AND status = 'W toku' AND summary !~ 'Spotkania'"
    
#     # Parametry zapytania
#     $body = @{
#         jql = $jql
#         maxResults = $MaxResults
#         fields = @("summary", "status", "priority", "assignee", "created", "updated", "issueType", "project", "customfield_10000", "description")
#     } | ConvertTo-Json -Depth 3
    
#     # URL do API Jira
#     $uri = "https://$JiraDomain/rest/api/3/search"
    
#     Write-Host "Wysyłanie zapytania JQL: $jql" -ForegroundColor Yellow
    
#     # Wywołanie API
#     $response = Invoke-RestMethod -Uri $uri -Headers $headers -Method Post -Body $body
    
#     # Sprawdzenie czy znaleziono zadania
#     if ($response.issues.Count -eq 0) {
#         Write-Host "Brak zadań w toku przypisanych do Ciebie." -ForegroundColor Green
#         return
#     }
    
#     Write-Host "`nIlość znalezionych zadań w toku przypisanych do Ciebie: $($response.issues.Count)" -ForegroundColor Green
#     Write-Host "Sprawdzanie repozytoriów Git dla kluczy zadań..." -ForegroundColor Cyan

#     $reposPath = "C:\Users\dobre\source\repos"
    
#     # Sprawdzenie czy folder istnieje
#     if (-not (Test-Path $reposPath)) {
#         Write-Error "Folder $reposPath nie istnieje!"
#         exit 1
#     }
    
#     # Pobranie listy wszystkich repozytoriów Git
#     $gitRepos = Get-ChildItem -Path $reposPath -Directory | Where-Object {
#         Test-Path (Join-Path $_.FullName ".git")
#     }
    
#     if ($gitRepos.Count -eq 0) {
#         Write-Host "⚠️ Nie znaleziono repozytoriów Git w folderze $reposPath" -ForegroundColor Yellow
#     } else {
#         Write-Host "📘 Znaleziono $($gitRepos.Count) repozytoriów Git" -ForegroundColor Green
#     }
    
#     # Wyświetlenie zadań i szukanie odpowiadających branchy
#     foreach ($issue in $response.issues) {
        
#         $issueKey = $issue.key
#         $foundRepos = @()
        
#         Write-Host "`n🔍 Szukanie branchy z kluczem '$issueKey':" -ForegroundColor Cyan
        
#         foreach ($repo in $gitRepos) {
#             try {
#                 Push-Location $repo.FullName
                
#                 # Pobranie wszystkich branchy (tylko lokalnych)
#                 $branches = git branch --list 2>$null | ForEach-Object { $_.Trim() -replace '^\*\s*', '' }
                
#                 # Filtrowanie branchy zawierających klucz zadania
#                 $matchingBranches = $branches | Where-Object { $_ -match $issueKey }
                
#                 if ($matchingBranches) {
#                     $foundRepos += @{
#                         RepoName = $repo.Name
#                         RepoPath = $repo.FullName
#                         Branches = $matchingBranches
#                     }
                    
#                     Write-Host "  ✅ $($repo.Name)" -ForegroundColor Green
#                     foreach ($branch in $matchingBranches) {
#                         Write-Host "    📌 $branch" -ForegroundColor Yellow
#                     }
                    
#                     # Sprawdzenie aktualnego brancha
#                     $currentBranch = git branch --show-current 2>$null
#                     if ($currentBranch) {
#                         Write-Host "    🎯 Aktualny branch: $currentBranch" -ForegroundColor Magenta
#                         if ($currentBranch -match $issueKey) {
#                             Write-Host "    ⭘ Pracujesz obecnie na branchu dla tego zadania!" -ForegroundColor Green
#                         }
#                     }
                    
#                     # Sprawdzenie ostatniego commita na znalezionym branchu
#                     foreach ($branch in $matchingBranches) {
#                         if ($branch -notmatch '^origin/') {  # Tylko lokalne branche
#                             try {
#                                 $lastCommit = git log -1 --pretty=format:"%h - %s (%cr)" $branch 2>$null
#                                 if ($lastCommit) {
#                                     Write-Host "    💾 Ostatni commit na $branch`: $lastCommit" -ForegroundColor Gray
#                                 }
#                             } catch {
#                                 # Ignoruj błędy dla branchy, które mogą nie istnieć lokalnie
#                             }
#                         }
#                     }
                    
#                     # Szukanie pliku .sln w repozytorium
#                     $solutionFiles = Get-ChildItem -Path $repo.FullName -Filter "*.sln" -Recurse | Select-Object -First 1
#                     if ($solutionFiles) {
#                         Write-Host "    🔧 Znaleziono rozwiązanie: $($solutionFiles.Name)" -ForegroundColor Cyan
#                         Write-Host "    📂 Ścieżka: $($solutionFiles.FullName)" -ForegroundColor Gray
                        
#                         # Sprawdzenie czy Visual Studio 2022 jest zainstalowany
#                         $vsPath = "${env:ProgramFiles}\Microsoft Visual Studio\2022\*\Common7\IDE\devenv.exe"
#                         $vsExecutable = Get-ChildItem -Path $vsPath -ErrorAction SilentlyContinue | Select-Object -First 1
                        
#                         if ($vsExecutable) {
#                             Write-Host "    🚀 Uruchamianie Visual Studio 2022..." -ForegroundColor Green
#                             try {
#                                 Start-Process -FilePath $vsExecutable.FullName -ArgumentList "`"$($solutionFiles.FullName)`"" -WindowStyle Minimized
#                                 Write-Host "    ✅ Visual Studio 2022 został uruchomiony!" -ForegroundColor Green
#                             } catch {
#                                 Write-Host "    ❌ Błąd przy uruchamianiu Visual Studio: $($_.Exception.Message)" -ForegroundColor Red
#                             }
#                         } else {
#                             Write-Host "    ⚠️ Visual Studio 2022 nie został znaleziony!" -ForegroundColor Yellow
#                         }
#                     } else {
#                         Write-Host "    ⚠️ Nie znaleziono pliku .sln w repozytorium" -ForegroundColor Yellow
#                     }
                    
#                     # Otwieranie zadania w przeglądarce Chrome
#                     $jiraUrl = "https://$JiraDomain/browse/$issueKey"
#                     Write-Host "    🌘 Uruchamianie Chrome z zadaniem..." -ForegroundColor Cyan
                    
#                     # Szukanie Chrome w różnych lokalizacjach
#                     $chromePaths = @(
#                         "${env:ProgramFiles}\Google\Chrome\Application\chrome.exe",
#                         "${env:ProgramFiles(x86)}\Google\Chrome\Application\chrome.exe",
#                         "${env:LOCALAPPDATA}\Google\Chrome\Application\chrome.exe"
#                     )
                    
#                     $chromeExecutable = $null
#                     foreach ($chromePath in $chromePaths) {
#                         if (Test-Path $chromePath) {
#                             $chromeExecutable = $chromePath
#                             break
#                         }
#                     }
                    
#                     if ($chromeExecutable) {
#                         try {
#                             Start-Process -FilePath $chromeExecutable -ArgumentList "--new-tab", $jiraUrl -WindowStyle Minimized
#                             Write-Host "    ✅ Chrome został uruchomiony!" -ForegroundColor Green
#                         } catch {
#                             Write-Host "    ❌ Błąd przy uruchamianiu Chrome: $($_.Exception.Message)" -ForegroundColor Red
#                         }
#                     } else {
#                         Write-Host "    ⚠️ Chrome nie został znaleziony!" -ForegroundColor Yellow
                        
#                         # Alternatywnie spróbuj otworzyć w domyślnej przeglądarce
#                         try {
#                             Start-Process $jiraUrl
#                             Write-Host "    ✅ Zadanie otwarte w domyślnej przeglądarce!" -ForegroundColor Green
#                         } catch {
#                             Write-Host "    ❌ Nie udało się otworzyć w żadnej przeglądarce" -ForegroundColor Red
#                         }
#                     }
                    
#                     # Otwieranie Slacka
#                     Write-Host "    💬 Uruchamianie Slack..." -ForegroundColor Cyan
                    
#                     # Szukanie Slacka w różnych lokalizacjach
#                     $slackPaths = @(
#                         "${env:LOCALAPPDATA}\slack\slack.exe",
#                         "${env:ProgramFiles}\Slack\slack.exe",
#                         "${env:ProgramFiles(x86)}\Slack\slack.exe"
#                     )
                    
#                     $slackExecutable = $null
#                     foreach ($slackPath in $slackPaths) {
#                         if (Test-Path $slackPath) {
#                             $slackExecutable = $slackPath
#                             break
#                         }
#                     }
                    
#                     if ($slackExecutable) {
#                         try {
#                             Start-Process -FilePath $slackExecutable -WindowStyle Minimized
#                             Write-Host "    ✅ Slack został uruchomiony!" -ForegroundColor Green
#                         } catch {
#                             Write-Host "    ❌ Błąd przy uruchamianiu Slack: $($_.Exception.Message)" -ForegroundColor Red
#                         }
#                     } else {
#                         Write-Host "    ⚠️ Slack nie został znaleziony lokalnie!" -ForegroundColor Yellow
                        
#                         # Alternatywnie otwórz Slack w przeglądarce
#                         try {
#                             $slackUrl = "https://slack.com/signin"
#                             if ($chromeExecutable) {
#                                 Start-Process -FilePath $chromeExecutable -ArgumentList "--new-tab", $slackUrl -WindowStyle Minimized
#                             } else {
#                                 Start-Process $slackUrl
#                             }
#                             Write-Host "    ✅ Slack otwarty w przeglądarce!" -ForegroundColor Green
#                         } catch {
#                             Write-Host "    ❌ Nie udało się otworzyć Slack" -ForegroundColor Red
#                         }
#                     }
                    
#                     # Otwieranie Outlook
#                     Write-Host     📧 Uruchamianie Outlook..." -ForegroundColor Cyan
                    
#                     # Szukanie Outlook w różnych lokalizacjach
#                     $outlookPaths = @(
#                         "${env:ProgramFiles}\Microsoft Office\root\Office16\OUTLOOK.EXE",
#                         "${env:ProgramFiles(x86)}\Microsoft Office\root\Office16\OUTLOOK.EXE",
#                         "${env:ProgramFiles}\Microsoft Office\Office16\OUTLOOK.EXE",
#                         "${env:ProgramFiles(x86)}\Microsoft Office\Office16\OUTLOOK.EXE"
#                     )
                    
#                     $outlookExecutable = $null
#                     foreach ($outlookPath in $outlookPaths) {
#                         if (Test-Path $outlookPath) {
#                             $outlookExecutable = $outlookPath
#                             break
#                         }
#                     }
                    
#                     if ($outlookExecutable) {
#                         try {
#                             Start-Process -FilePath $outlookExecutable -WindowStyle Minimized
#                             Write-Host "    ✅ Outlook został uruchomiony!" -ForegroundColor Green
#                         } catch {
#                             Write-Host "    ❌ Błąd przy uruchamianiu Outlook: $($_.Exception.Message)" -ForegroundColor Red
#                         }
#                     } else {
#                         Write-Host "    ⚠️ Outlook nie został znaleziony lokalnie!" -ForegroundColor Yellow
                        
#                         # Alternatywnie otwórz Outlook w przeglądarce
#                         try {
#                             $outlookUrl = "https://outlook.live.com"
#                             if ($chromeExecutable) {
#                                 Start-Process -FilePath $chromeExecutable -ArgumentList "--new-tab", $outlookUrl -WindowStyle Minimized
#                             } else {
#                                 Start-Process $outlookUrl
#                             }
#                             Write-Host "    ✅ Outlook otwarty w przeglądarce!" -ForegroundColor Green
#                         } catch {
#                             Write-Host "    ❌ Nie udało się otworzyć Outlook" -ForegroundColor Red
#                         }
#                     }
                    
#                     Write-Host "`n🎯 Wszystkie aplikacje zostały uruchomione dla zadania $issueKey" -ForegroundColor Green
#                     Write-Host "💻 Visual Studio, 🌘 Chrome, 💬 Slack, 📧 Outlook" -ForegroundColor Cyan
#                 }
                
#                 Pop-Location
#             } catch {
#                 Pop-Location
#                 Write-Host "  ❌ Błąd przy sprawdzaniu $($repo.Name): $($_.Exception.Message)" -ForegroundColor Red
#             }
#         }
        
#         if ($foundRepos.Count -eq 0) {
#             Write-Host "  ❌ Nie znaleziono branchy dla klucza '$issueKey'" -ForegroundColor Red
#         } else {
#             Write-Host "`n📊 Podsumowanie dla $issueKey`:" -ForegroundColor Cyan
#             Write-Host "  Znaleziono w $($foundRepos.Count) repozytorium(ach)" -ForegroundColor White
#             Write-Host "  🚀 Uruchamianie środowiska pracy..." -ForegroundColor Yellow
            
#             # Daj czas aplikacjom na uruchomienie
#             Start-Sleep -Seconds 3
            
#             Write-Host "`n✅ Środowisko pracy gotowe!" -ForegroundColor Green
#             Write-Host "🎉 Miłej pracy nad zadaniem $issueKey!" -ForegroundColor Cyan
            
#             # Zakończ działanie programu po uruchomieniu aplikacji
#             Write-Host "`n👋 Program kończy działanie..." -ForegroundColor Gray
#             exit 0
#         }
#     }
    



