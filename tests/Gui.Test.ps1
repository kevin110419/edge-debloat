# GUI 가 Edge-Debloat.ps1 과 맞물리는지 점검합니다. 창을 띄우지 않고, Edge 와 시스템 설정은 바꾸지 않습니다.
#   powershell -ExecutionPolicy Bypass -File .\tests\Gui.Test.ps1
$ErrorActionPreference = 'Stop'

function Assert-Equal {
    param([string]$Name, $Actual, $Expected)
    if ("$Actual" -ne "$Expected") { throw "실패: $Name (현재 '$Actual', 기대 '$Expected')" }
    Write-Host "통과: $Name"
}
function Wait-Run {
    $deadline = (Get-Date).AddSeconds(120)
    while ($run.Ps) {
        if ((Get-Date) -gt $deadline) { throw '시간 초과' }
        Update-Run
        Start-Sleep -Milliseconds 20
    }
}
function Get-LogText { (New-Object Windows.Documents.TextRange $ui.Log.Document.ContentStart, $ui.Log.Document.ContentEnd).Text }

$temp = Join-Path ([IO.Path]::GetTempPath()) "edge-debloat-gui-test-$PID"
$realLocalAppData = $env:LOCALAPPDATA
$realCulture = [Threading.Thread]::CurrentThread.CurrentUICulture
try {
    New-Item -ItemType Directory -Path $temp | Out-Null
    $env:LOCALAPPDATA = Join-Path $temp 'local'

    foreach ($culture in 'en-US', 'ko-KR') {
        [Threading.Thread]::CurrentThread.CurrentUICulture = $culture
        . (Join-Path $PSScriptRoot '..\Edge-Debloat-GUI.ps1')
        Assert-Equal "${culture}: 적용 버튼" $ui.Apply.Content @{ 'en-US' = 'Apply'; 'ko-KR' = '적용' }[$culture]
        Start-Run @{ Action = 'Status'; BackupRoot = (Join-Path $temp 'backups') } 'Status'
        Wait-Run
        Assert-Equal "${culture}: 상태 점검 성공" $run.Failed 'False'
        Assert-Equal "${culture}: 상태 출력" (Get-LogText).Contains('== edge://flags ==') 'True'
        if ($culture -eq 'en-US') {
            $korean = @($ui.Groups.Children | Where-Object { $_.Content -match '[가-힣]' })
            Assert-Equal '정책 분류의 영어 이름' $korean.Count 0
            $worker.Dispose()
        }
    }
    $policies = $worker.SessionStateProxy.GetVariable('EdgePolicies')
    Assert-Equal '정책 분류 목록' $ui.Groups.Children.Count $policies.Count
    Assert-Equal '검색 엔진 목록' $ui.Engines.Children.Count $worker.SessionStateProxy.GetVariable('SearchPresets').Count

    # 창에서 고른 분류만 적용 대상이 되어야 합니다.
    $names = @($policies.Keys)
    foreach ($name in $names) { $sync.Groups[$name] = $name -in $names[1], $names[7] }
    Assert-Equal '고른 정책 분류만 적용' ((Invoke-Worker 'Select-PolicyGroups') -join '|') ($names[1], $names[7] -join '|')

    # Edge-Debloat.ps1 의 질문이 바뀌면 GUI 의 문구도 맞춰야 합니다. 콘솔에서만 묻는 질문은 뺍니다.
    $ast = [Management.Automation.Language.Parser]::ParseFile($CliPath, [ref]$null, [ref]$null)
    $calls = $ast.FindAll({ param($n) $n -is [Management.Automation.Language.CommandAst] -and $n.GetCommandName() -in 'Read-Host', 'Confirm-Action' }, $true)
    $asked = 0
    foreach ($call in $calls) {
        $function = $call.Parent
        while ($function -isnot [Management.Automation.Language.FunctionDefinitionAst]) { $function = $function.Parent }
        if ($function.Name -in 'Confirm-Action', 'Select-PolicyGroups', 'Read-SearchSelection') { continue }
        $question = $call.CommandElements[1].Value
        Assert-Equal "질문 문구: $question" @($Prompts.Keys | Where-Object { $question -match $_ }).Count 1
        $asked++
    }
    Assert-Equal '질문 문구 수' $asked $Prompts.Count

    # 입력 -> 매개변수
    $ui.Engines.Children[1].IsChecked = $true
    $ui.Custom.Text = "Wiki=https://example.com/?q=%s,x`r`n"
    $ui.DefaultEngine.SelectedIndex = 1
    $params = Get-RunParams 'Search'
    Assert-Equal '검색 엔진' ($params.SearchEngines -join '|') 'DuckDuckGo|Wiki=https://example.com/?q=%s,x'
    Assert-Equal '기본 검색 엔진' $params.DefaultSearch 'Wiki=https://example.com/?q=%s,x'
    $ui.Custom.Text = ''
    Assert-Equal '지운 엔진은 기본에서 빠짐' $ui.DefaultEngine.SelectedItem 'DuckDuckGo'
    $ui.Interval.SelectedIndex = 2
    $ui.Day.SelectedIndex = 1
    $params = Get-RunParams 'Schedule'
    Assert-Equal '자동 백업' "$($params.Interval) $($params.DayOfWeek) $($params.At) $($params.Keep)" 'Weekly Monday 12:00 14'
    $ui.Keep.Text = '1001'
    $message = try { Get-RunParams 'Schedule' } catch { $_.Exception.Message }
    Assert-Equal '잘못된 보존 개수 거부' $message (Get-Text 'badKeep')

    foreach ($name in '20260101-120000', '20260102-120000', '20260103-120000-pre-restore') {
        New-Item -ItemType Directory -Path (Join-Path $temp "backups\$name") -Force | Out-Null
        [IO.File]::WriteAllText((Join-Path $temp "backups\$name\manifest.json"), '{}')
    }
    $ui.BackupRoot.Text = Join-Path $temp 'backups'
    Update-Backups
    Assert-Equal '백업 목록' $ui.Backups.Items.Count 3
    Assert-Equal '기본으로 고른 백업' $ui.Backups.SelectedItem '20260102-120000'

    # 질문, 취소, 오류 종료
    $CliPath = Join-Path $temp 'fake.ps1'
    [IO.File]::WriteAllText($CliPath, @'
param($Action)
Write-Host 'before'
if ((Read-Host 'question (y/N)') -eq 'y') { Write-Host 'accepted' }
if ((Read-Host 'secret' -AsSecureString).Length -eq 3) { Write-Host 'secret ok' }
Write-Host 'bad' -ForegroundColor Red
exit 1
'@)
    $prompted = New-Object Collections.ArrayList
    function Show-Prompt { param($Raw, $Secure, $Context)
        [void]$prompted.Add("$Raw/$Context")
        if (-not $Secure) { return 'y' }
        $answer = New-Object Security.SecureString
        foreach ($char in 'abc'.ToCharArray()) { $answer.AppendChar($char) }
        $answer
    }
    Start-Run @{ Action = 'x' } 'fake'
    Wait-Run
    Assert-Equal '질문과 직전 출력' ($prompted -join '|') 'question (y/N)/before|secret/accepted'
    Assert-Equal '질문의 답 전달' (Get-LogText).Contains('secret ok') 'True'
    Assert-Equal '오류 표시' $run.Failed 'True'

    function Show-Prompt { $null }
    Start-Run @{ Action = 'x' } 'fake'
    Wait-Run
    Assert-Equal '취소하면 중단' ((Get-LogText).Contains('취소됨') -and -not (Get-LogText).Contains('bad')) 'True'
    Assert-Equal '취소 표시' $ui.State.Text '취소됨: fake'

    Write-Host '모두 통과' -ForegroundColor Green
}
finally {
    $env:LOCALAPPDATA = $realLocalAppData
    [Threading.Thread]::CurrentThread.CurrentUICulture = $realCulture
    Remove-Item -LiteralPath $temp -Recurse -Force -ErrorAction SilentlyContinue
}
