# 가짜 Edge 프로필로 백업과 복원을 점검합니다. 실제 Edge 프로필, 정책, 서비스는 바꾸지 않습니다.
#   powershell -ExecutionPolicy Bypass -File .\tests\Backup-Restore.Test.ps1
$ErrorActionPreference = 'Stop'

function Assert-Equal {
    param([string]$Name, $Actual, $Expected)
    if ("$Actual" -ne "$Expected") { throw "실패: $Name (현재 '$Actual', 기대 '$Expected')" }
    Write-Host "통과: $Name"
}

$temp    = Join-Path ([IO.Path]::GetTempPath()) "edge-debloat-test-$PID"
$testKey = "HKCU\Software\Edge-Debloat-Test-$PID"
$realLocalAppData = $env:LOCALAPPDATA
try {
    $env:LOCALAPPDATA = Join-Path $temp 'local'
    . (Join-Path $PSScriptRoot '..\Edge-Debloat.ps1') Status -Force -BackupRoot (Join-Path $temp 'backups') | Out-Null

    # 실제 Edge 실행 여부와 레지스트리에 영향을 받지 않게 바꿉니다.
    function Test-EdgeRunning { $false }
    $RegistryKeys = @(@{ Id = 'edge-user-hkcu'; Part = 'Settings'; Key = $testKey })

    function Set-TestFile { param([string]$Rel, [string]$Text)
        $path = Join-Path $UserData $Rel
        New-Item -ItemType Directory -Path (Split-Path $path -Parent) -Force | Out-Null
        [IO.File]::WriteAllText($path, $Text, $Utf8NoBom)
    }
    function Get-TestFile { param([string]$Rel) [IO.File]::ReadAllText((Join-Path $UserData $Rel), $Utf8NoBom) }
    function Set-TestProfile { param([string]$Tag)
        Set-TestFile 'Local State' "{`"browser`":{`"tag`":`"$Tag`"},`"os_crypt`":{`"encrypted_key`":`"key-$Tag`"},`"profile`":{}}"
        Set-TestFile 'Profile 2\Preferences' "prefs-$Tag"
        Set-TestFile 'Profile 2\Bookmarks' "즐겨찾기-$Tag"
        Set-TestFile 'Profile 2\Login Data' "login-$Tag"
        Set-RegValue $testKey 'mac' "mac-$Tag"
    }

    Set-TestProfile 'old'
    $old = New-EdgeBackup ''

    # 북마크만
    Set-TestProfile 'new'
    $Parts = @('Bookmarks')
    Invoke-Restore
    Assert-Equal '북마크만: 북마크 복원' (Get-TestFile 'Profile 2\Bookmarks') '즐겨찾기-old'
    Assert-Equal '북마크만: 암호 유지' (Get-TestFile 'Profile 2\Login Data') 'login-new'
    Assert-Equal '북마크만: 키 유지' (Get-TestFile 'Local State' | ConvertFrom-Json).os_crypt.encrypted_key 'key-new'

    # 암호만: 암호화 키도 함께 돌아와야 암호를 풀 수 있습니다.
    Set-TestProfile 'new'
    $Parts = @('Passwords')
    Invoke-Restore
    $state = Get-TestFile 'Local State' | ConvertFrom-Json
    Assert-Equal '암호만: 암호 복원' (Get-TestFile 'Profile 2\Login Data') 'login-old'
    Assert-Equal '암호만: 키 복원' $state.os_crypt.encrypted_key 'key-old'
    Assert-Equal '암호만: 나머지 Local State 유지' $state.browser.tag 'new'

    # 설정만: 지금 암호를 계속 풀 수 있도록 키는 그대로여야 합니다.
    Set-TestProfile 'new'
    $Parts = @('Settings')
    Invoke-Restore
    $state = Get-TestFile 'Local State' | ConvertFrom-Json
    Assert-Equal '설정만: 설정 복원' (Get-TestFile 'Profile 2\Preferences') 'prefs-old'
    Assert-Equal '설정만: Local State 복원' $state.browser.tag 'old'
    Assert-Equal '설정만: 키 유지' $state.os_crypt.encrypted_key 'key-new'
    Assert-Equal '설정만: 레지스트리 복원' (Get-RegValue $testKey 'mac') 'mac-old'

    # 정책 키는 통째로 교체해, 백업 이후에 추가한 값이 남지 않아야 합니다.
    $RegistryKeys = @(@{ Id = 'edge-user-hkcu'; Part = 'Policies'; Key = $testKey })
    Set-RegValue $testKey 'added' 1
    Restore-Registry $old ([pscustomobject]@{ Registry = [pscustomobject]@{ 'edge-user-hkcu' = $true } }) 'Policies'
    Assert-Equal '정책: 백업 값 복원' (Get-RegValue $testKey 'mac') 'mac-old'
    Assert-Equal '정책: 추가한 값 제거' (Get-RegValue $testKey 'added') ''
    $RegistryKeys = @(@{ Id = 'edge-user-hkcu'; Part = 'Settings'; Key = $testKey })

    # 다른 PC 또는 Windows 재설치 후
    Set-TestProfile 'new'
    function Get-MachineId { 'other' }
    $Parts = @('Bookmarks', 'Passwords', 'Settings')
    Invoke-Restore
    Assert-Equal '다른 PC: 북마크 복원' (Get-TestFile 'Profile 2\Bookmarks') '즐겨찾기-old'
    Assert-Equal '다른 PC: 암호 파일 유지' (Get-TestFile 'Profile 2\Login Data') 'login-new'
    Assert-Equal '다른 PC: 키 유지' (Get-TestFile 'Local State' | ConvertFrom-Json).os_crypt.encrypted_key 'key-new'

    # 암호 CSV: 백업에는 암호화된 파일만 남고, 다른 PC 에서는 백업 암호로 풀어 가져온 뒤 평문을 지웁니다.
    $PlainCsvDir = Join-Path $temp 'plain'
    $csvText = "url,username,password`r`nhttps://example.com,사용자,비밀값-1234`r`n"
    function Export-PasswordCsv { param($ProfileDir, $File) [IO.File]::WriteAllText($File, $csvText, $Utf8NoBom); $true }
    $answers = New-Object Collections.Queue
    function Read-Host { param($Prompt, [switch]$AsSecureString)
        if ($AsSecureString) {
            $secure = New-Object Security.SecureString
            foreach ($char in $answers.Dequeue().ToCharArray()) { $secure.AppendChar($char) }
            return $secure
        }
        $script:importText = [IO.File]::ReadAllText((Join-Path $PlainCsvDir 'Profile 2.csv'), $Utf8NoBom)
    }

    # 같은 초에 만든 백업은 이름순이 만든 순서와 다를 수 있습니다.
    function Get-NewestBackup { (Get-EdgeBackups | Sort-Object CreationTime | Select-Object -Last 1).FullName }

    $KeepSpecified = $true
    Invoke-Backup
    $autoBackup = Get-NewestBackup
    Assert-Equal '자동 백업: 백업 암호가 없으면 CSV 없음' @(Get-PasswordCsvs $autoBackup).Count 0
    Remove-Item -LiteralPath $autoBackup -Recurse -Force
    $KeepSpecified = $false

    foreach ($answer in 'short', '백업암호-1234', '백업암호-다름', '백업암호-1234', '백업암호-1234') { $answers.Enqueue($answer) }
    Invoke-Backup
    Assert-Equal '백업 암호: 짧거나 다른 입력은 다시 물음' $answers.Count 0
    $csvBackup = Get-NewestBackup
    Assert-Equal '암호 CSV: 암호화된 파일만 저장' (@(Get-ChildItem -LiteralPath (Join-Path $csvBackup 'passwords')).Name -join ',') 'Profile 2.csv.enc'
    $encrypted = [IO.File]::ReadAllBytes((Join-Path $csvBackup 'passwords\Profile 2.csv.enc'))
    Assert-Equal '암호 CSV: 내용 노출 없음' $Utf8NoBom.GetString($encrypted).Contains('example.com') 'False'
    Assert-Equal '암호 CSV: 평문 삭제' (Test-Path -LiteralPath $PlainCsvDir) 'False'
    Assert-Equal '백업 암호: 평문으로 저장하지 않음' ([IO.File]::ReadAllText($BackupPasswordFile)).Contains('백업암호') 'False'

    $saved = Get-SavedBackupPassword
    $encrypted[40] = $encrypted[40] -bxor 1
    Assert-Equal '암호 CSV: 손상된 파일 거부' ($null -eq (Unprotect-Csv $encrypted $saved)) 'True'

    function Export-PasswordCsv { param($ProfileDir, $File) [IO.File]::WriteAllText($File, $csvText, $Utf8NoBom); throw '중단' }
    Invoke-Backup
    Assert-Equal '내보내기 실패: CSV 없음' @(Get-PasswordCsvs (Get-NewestBackup)).Count 0
    Assert-Equal '내보내기 실패: 평문 삭제' (Test-Path -LiteralPath $PlainCsvDir) 'False'

    Remove-Item -LiteralPath $BackupPasswordFile
    function Get-MachineId { 'another' }
    $BackupPath = $csvBackup
    $Parts = @('Passwords')
    foreach ($answer in '틀린암호-1234', '백업암호-1234') { $answers.Enqueue($answer) }
    Invoke-Restore
    Assert-Equal '암호 CSV: 틀린 암호 뒤 올바른 암호로 풂' $importText $csvText
    Assert-Equal '암호 CSV: 가져온 뒤 평문 삭제' (Test-Path -LiteralPath $PlainCsvDir) 'False'

    $importText = ''
    $answers.Enqueue('')
    Invoke-Restore
    Assert-Equal '암호 CSV: 빈 입력은 건너뜀' $importText ''

    Move-Item -LiteralPath (Join-Path $csvBackup 'passwords\Profile 2.csv.enc') -Destination (Join-Path $csvBackup 'passwords\Default.csv')
    Assert-Equal '이전 버전의 평문 CSV 인식' (Expand-PasswordCsvs @(Get-PasswordCsvs $csvBackup)) (Join-Path $csvBackup 'passwords\Default.csv')
    Remove-PlainCsvs

    $BackupPath = $old
    $Parts = @('Bookmarks', 'Passwords', 'Settings')

    # Edge 를 한 번도 실행하지 않은 환경
    Remove-Item -LiteralPath $UserData -Recurse -Force
    Invoke-Restore
    Assert-Equal '빈 환경: 설정 복원' (Get-TestFile 'Profile 2\Preferences') 'prefs-old'
    Assert-Equal '빈 환경: 복원 못 하는 키는 비움' (Get-TestFile 'Local State' | ConvertFrom-Json).os_crypt.encrypted_key ''

    # 보존 개수: 수동 백업과, CSV 가 있는 가장 최근 자동 백업은 남깁니다.
    foreach ($day in 1..5) {
        $dir = Join-Path $BackupRoot "2020010$day-120000-auto"
        New-Item -ItemType Directory -Path (Join-Path $dir 'passwords') -Force | Out-Null
        [IO.File]::WriteAllText((Join-Path $dir 'manifest.json'), '{}')
        if ($day -le 2) { [IO.File]::WriteAllText((Join-Path $dir 'passwords\Default.csv.enc'), 'x') }
    }
    $Keep = 2
    Remove-OldBackups
    $left = @(Get-EdgeBackups | Where-Object { $_.Name -like '*-auto' } | ForEach-Object { $_.Name.Substring(0, 8) }) -join ','
    Assert-Equal '자동 백업 보존' $left '20200102,20200104,20200105'
    Assert-Equal '수동 백업 보존' (Test-Path -LiteralPath $old) 'True'

    Write-Host '모두 통과' -ForegroundColor Green
}
finally {
    $env:LOCALAPPDATA = $realLocalAppData
    Remove-Item -LiteralPath $temp -Recurse -Force -ErrorAction SilentlyContinue
    Remove-Item -LiteralPath "Registry::HKEY_CURRENT_USER\Software\Edge-Debloat-Test-$PID" -Recurse -Force -ErrorAction SilentlyContinue
}
