#requires -Version 5.1

<#
.SYNOPSIS
    Edge-Debloat.ps1 의 창 버전입니다. 실제 작업은 같은 폴더의 Edge-Debloat.ps1 이 합니다.

.EXAMPLE
    powershell -ExecutionPolicy Bypass -File .\Edge-Debloat-GUI.ps1
#>
$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName PresentationFramework, System.Windows.Forms

$CliPath = Join-Path $PSScriptRoot 'Edge-Debloat.ps1'

# =============================================================================
#  문구
# =============================================================================

$Lang = if ([Globalization.CultureInfo]::CurrentUICulture.TwoLetterISOLanguageName -eq 'ko') { 0 } else { 1 }

# 이름 = 한국어, 영어
$Texts = @{
    adminNote     = '지금은 상태 점검, 백업, 자동 백업과 북마크·암호·설정 복원만 실행할 수 있습니다. 나머지는 관리자 권한이 필요합니다.', 'Only status, backup, automatic backup, and restoring favorites, passwords and settings are available now. Everything else needs administrator rights.'
    elevate       = '관리자 권한으로 다시 시작', 'Restart as administrator'
    tabDebloat    = '디블로트', 'Debloat'
    tabSearch     = '검색 엔진', 'Search engines'
    tabBackup     = '백업과 복원', 'Backup and restore'
    scope         = '범위', 'Scope'
    partPolicies  = '정책', 'Policies'
    partBackground = '서비스, 예약 작업, 자동 실행', 'Services, scheduled tasks, autorun'
    partFlags     = 'AI 관련 edge://flags', 'AI-related edge://flags'
    partSettings  = '설정', 'Settings'
    partBookmarks = '북마크', 'Favorites'
    partPasswords = '암호', 'Passwords'
    groups        = '적용할 정책 분류 (선택하지 않은 분류는 기존 값을 그대로 둠)', 'Policy categories to apply (unselected categories keep their existing values)'
    allowUpdate   = 'Edge 업데이트 허용', 'Allow Edge updates'
    status        = '상태 점검', 'Check status'
    apply         = '적용', 'Apply'
    revert        = 'Edge 기본값으로 되돌리기', 'Revert to Edge defaults'
    engines       = '등록할 검색 엔진', 'Search engines to register'
    custom        = '직접 추가 (한 줄에 하나씩 이름=URL, 검색어 자리는 %s)', 'Custom engines (one Name=URL per line, %s marks the search term)'
    defaultEngine = '기본 검색 엔진', 'Default search engine'
    mandatory     = '목록 고정 (Edge 설정에서 엔진을 추가할 수 없음)', 'Lock the list (engines cannot be added in Edge settings)'
    search        = '등록', 'Register'
    searchReset   = '검색 엔진 정책 지우기', 'Remove search engine policy'
    backupRoot    = '백업 폴더', 'Backup folder'
    browse        = '찾아보기', 'Browse'
    passwordCsv   = '암호 CSV도 저장 (Edge 창과 Windows 인증 창이 표시됨)', 'Also save a password CSV (opens an Edge window and a Windows Security prompt)'
    backup        = '지금 백업', 'Back up now'
    restore       = '복원', 'Restore'
    backupToUse   = '복원할 백업', 'Backup to restore'
    schedule      = '자동 백업', 'Automatic backup'
    interval      = '주기', 'Interval'
    hourly        = '매시간', 'Hourly'
    daily         = '매일', 'Daily'
    weekly        = '매주', 'Weekly'
    day           = '요일', 'Day'
    time          = '시각', 'Time'
    hour          = '시', 'Hour'
    minute        = '분', 'Minute'
    keep          = '보존 개수 (0 = 지우지 않음)', 'Backups to keep (0 = never delete)'
    register      = '예약 등록', 'Schedule'
    unregister    = '예약 삭제', 'Remove schedule'
    closeEdge     = 'Edge가 실행 중이면 종료하고 진행', 'Close Edge first if it is running'
    log           = '실행 결과', 'Output'
    running       = '실행 중: {0}', 'Running: {0}'
    done          = '완료: {0}', 'Finished: {0}'
    failed        = '오류가 있습니다. 실행 결과를 확인하세요: {0}', 'There were errors. Check the output: {0}'
    cancelledRun  = '취소됨: {0}', 'Cancelled: {0}'
    noCli         = 'Edge-Debloat.ps1을 찾을 수 없습니다. 이 파일과 같은 폴더에 두세요: {0}', 'Edge-Debloat.ps1 was not found. Keep it in the same folder as this file: {0}'
    noParts       = '범위를 하나 이상 선택하세요.', 'Select at least one item in the scope.'
    noEngines     = '검색 엔진을 하나 이상 선택하세요.', 'Select at least one search engine.'
    noBackup      = '복원할 백업이 없습니다.', 'There is no backup to restore.'
    badKeep       = '보존 개수는 0에서 1000 사이의 숫자여야 합니다.', 'Backups to keep must be a number from 0 to 1000.'
    busy          = '실행 중인 작업이 끝난 뒤에 닫을 수 있습니다.', 'You can close the window after the current operation finishes.'
    cancelled     = '취소됨', 'Cancelled'
    ok            = '확인', 'OK'
    cancel        = '취소', 'Cancel'
    yes           = '예', 'Yes'
    no            = '아니요', 'No'
    askSearch     = '이 목록을 검색 엔진 정책으로 기록할까요?', 'Write this list as the search engine policy?'
    askReset      = '검색 엔진 정책을 지울까요?', 'Remove the search engine policy?'
    askRevert     = 'Edge-Debloat가 적용한 항목을 Edge 기본값으로 되돌릴까요?', 'Return the items applied by Edge-Debloat to Edge defaults?'
    askRestore    = '현재 상태를 이 백업으로 덮어쓸까요?', 'Overwrite the current state with this backup?'
    askNew        = '암호 CSV를 암호화할 백업 암호를 정하세요(8자 이상). 다른 PC나 Windows 재설치 후 복원할 때 필요하며, 잊으면 CSV를 풀 수 없습니다.', 'Choose a backup password (8 characters or more) to encrypt the password CSV. You need it to restore on another PC or after reinstalling Windows. If you forget it, the CSV cannot be decrypted.'
    askAgain      = '백업 암호를 한 번 더 입력하세요.', 'Enter the backup password again.'
    askCsv        = '{0}의 백업 암호를 입력하세요. 비워 두면 건너뜁니다.', 'Enter the backup password for {0}. Leave it empty to skip.'
    askImport     = 'edge://settings/autofill/passwords > 더 보기 > 암호 가져오기에서 아래 파일을 고르세요. 가져오기를 마친 뒤 확인을 누르면 암호화를 푼 임시 파일을 지웁니다.', 'In edge://settings/autofill/passwords > More > Import passwords, choose the files below. Click OK after importing to delete the decrypted temporary files.'
}
function Get-Text { param([string]$Name) $Texts[$Name][$Lang] }

# 정책 분류의 영어 이름. 여기에 없는 분류는 Edge-Debloat.ps1 의 이름을 그대로 표시합니다.
$GroupNames = @{
    '계정 / 동기화'                          = 'Account / Sync'
    '텔레메트리 / 개인화'                    = 'Telemetry / Personalization'
    '입력/URL 을 MS 로 보내는 부가 서비스'   = 'Add-on services that send input/URLs to MS'
    '새 탭 페이지'                           = 'New tab page'
    '광고 / 권유 / MS 부가 기능'             = 'Ads / Promotions / MS extras'
    '백그라운드 상주 / 구성 요소 업데이트'   = 'Background / Component updates'
    '보안 DNS'                               = 'Secure DNS'
}

# Edge-Debloat.ps1 의 질문과 창에 표시할 문구. 여기에 없는 질문은 원문을 그대로 표시합니다.
$Prompts = [ordered]@{
    '^이 목록을 정책으로 기록할까요'          = 'askSearch'
    '^검색 엔진 정책을 지울까요'              = 'askReset'
    '^이 스크립트가 적용한 항목을 Edge 기본값' = 'askRevert'
    '^현재 상태를 이 백업으로 덮어쓸까요'     = 'askRestore'
    '^백업 암호$'                             = 'askNew'
    '^백업 암호 확인$'                        = 'askAgain'
    '^(.+) 의 백업 암호\('                    = 'askCsv'
    '^가져오기를 마친 뒤 Enter'               = 'askImport'
}
function Get-PromptText {
    param([string]$Raw)
    foreach ($pattern in $Prompts.Keys) {
        if ($Raw -match $pattern) { return (Get-Text $Prompts[$pattern]) -f $Matches[1] }
    }
    $Raw
}

# =============================================================================
#  창
# =============================================================================

# @이름@ 은 $Texts 의 문구로 바뀝니다.
function New-Window {
    param([string]$Xaml)
    $filled = [regex]::Replace($Xaml, '@(\w+)@', { param($m) [Security.SecurityElement]::Escape((Get-Text $m.Groups[1].Value)) })
    [Windows.Markup.XamlReader]::Parse($filled)
}

$window = New-Window @'
<Window xmlns="http://schemas.microsoft.com/winfx/2006/xaml/presentation" xmlns:x="http://schemas.microsoft.com/winfx/2006/xaml"
        Title="Edge Debloat" Width="860" Height="800" MinWidth="720" MinHeight="620" WindowStartupLocation="CenterScreen"
        FontFamily="Segoe UI, Malgun Gothic" FontSize="13">
  <Window.Resources>
    <Style TargetType="CheckBox"><Setter Property="Margin" Value="0,4,20,4"/><Setter Property="VerticalContentAlignment" Value="Center"/></Style>
    <Style TargetType="Button"><Setter Property="Padding" Value="14,5"/><Setter Property="Margin" Value="0,0,8,0"/></Style>
    <Style TargetType="GroupBox"><Setter Property="Padding" Value="8,6"/><Setter Property="Margin" Value="0,0,0,10"/></Style>
    <Style TargetType="Label"><Setter Property="Padding" Value="0"/><Setter Property="Margin" Value="0,0,8,0"/><Setter Property="VerticalAlignment" Value="Center"/></Style>
  </Window.Resources>
  <Grid Margin="12">
    <Grid.RowDefinitions>
      <RowDefinition Height="Auto"/><RowDefinition Height="Auto"/><RowDefinition Height="Auto"/><RowDefinition Height="*"/><RowDefinition Height="Auto"/>
    </Grid.RowDefinitions>

    <DockPanel x:Name="AdminBar" Margin="0,0,0,10">
      <Button x:Name="Elevate" DockPanel.Dock="Right" Margin="12,0,0,0" VerticalAlignment="Center" Content="@elevate@"/>
      <TextBlock TextWrapping="Wrap" VerticalAlignment="Center" Text="@adminNote@"/>
    </DockPanel>

    <TabControl x:Name="Tabs" Grid.Row="1" IsEnabled="False">
      <TabItem Header="@tabDebloat@" Padding="12,5">
        <StackPanel Margin="12">
          <GroupBox Header="@scope@">
            <WrapPanel x:Name="ApplyParts">
              <CheckBox x:Name="ApplyPolicies" Tag="Policies" IsChecked="True" Content="@partPolicies@"/>
              <CheckBox Tag="Background" IsChecked="True" Content="@partBackground@"/>
              <CheckBox Tag="Settings" IsChecked="True" Content="@partFlags@"/>
            </WrapPanel>
          </GroupBox>
          <GroupBox Header="@groups@" IsEnabled="{Binding IsChecked, ElementName=ApplyPolicies}">
            <UniformGrid x:Name="Groups" Columns="2"/>
          </GroupBox>
          <CheckBox x:Name="AllowUpdate" Margin="0,0,0,12" Content="@allowUpdate@"/>
          <WrapPanel>
            <Button x:Name="Status" Content="@status@"/>
            <Button x:Name="Apply" Content="@apply@"/>
            <Button x:Name="Revert" Content="@revert@"/>
          </WrapPanel>
        </StackPanel>
      </TabItem>

      <TabItem Header="@tabSearch@" Padding="12,5">
        <StackPanel Margin="12">
          <GroupBox Header="@engines@">
            <StackPanel>
              <UniformGrid x:Name="Engines" Columns="4"/>
              <Label Margin="0,8,0,4" Target="{Binding ElementName=Custom}" Content="@custom@"/>
              <TextBox x:Name="Custom" Height="58" AcceptsReturn="True" VerticalScrollBarVisibility="Auto"/>
            </StackPanel>
          </GroupBox>
          <DockPanel Margin="0,0,0,6">
            <Label Target="{Binding ElementName=DefaultEngine}" Content="@defaultEngine@"/>
            <ComboBox x:Name="DefaultEngine"/>
          </DockPanel>
          <CheckBox x:Name="Mandatory" Margin="0,4,0,12" Content="@mandatory@"/>
          <WrapPanel>
            <Button x:Name="Search" Content="@search@"/>
            <Button x:Name="SearchReset" Content="@searchReset@"/>
          </WrapPanel>
        </StackPanel>
      </TabItem>

      <TabItem Header="@tabBackup@" Padding="12,5">
        <StackPanel Margin="12">
          <DockPanel>
            <Label Target="{Binding ElementName=BackupRoot}" Content="@backupRoot@"/>
            <Button x:Name="Browse" DockPanel.Dock="Right" Margin="8,0,0,0" Content="@browse@"/>
            <TextBox x:Name="BackupRoot" IsReadOnly="True" VerticalContentAlignment="Center"/>
          </DockPanel>
          <CheckBox x:Name="PasswordCsv" Margin="0,10" IsChecked="True" Content="@passwordCsv@"/>
          <Button x:Name="Backup" HorizontalAlignment="Left" Margin="0,0,0,12" Content="@backup@"/>
          <UniformGrid Columns="2">
            <GroupBox Header="@restore@" Margin="0,0,6,0">
              <StackPanel>
                <Label Margin="0,0,0,4" Target="{Binding ElementName=Backups}" Content="@backupToUse@"/>
                <ComboBox x:Name="Backups"/>
                <WrapPanel x:Name="RestoreParts" Margin="0,8">
                  <CheckBox Tag="Bookmarks" IsChecked="True" Content="@partBookmarks@"/>
                  <CheckBox Tag="Passwords" IsChecked="True" Content="@partPasswords@"/>
                  <CheckBox Tag="Settings" IsChecked="True" Content="@partSettings@"/>
                  <CheckBox x:Name="RestorePolicies" Tag="Policies" IsChecked="True" Content="@partPolicies@"/>
                  <CheckBox x:Name="RestoreBackground" Tag="Background" IsChecked="True" Content="@partBackground@"/>
                </WrapPanel>
                <Button x:Name="Restore" HorizontalAlignment="Left" Content="@restore@"/>
              </StackPanel>
            </GroupBox>
            <GroupBox Header="@schedule@" Margin="6,0,0,0">
              <StackPanel>
                <WrapPanel>
                  <Label Margin="0,0,8,8" Target="{Binding ElementName=Interval}" Content="@interval@"/>
                  <ComboBox x:Name="Interval" SelectedIndex="1" Margin="0,0,16,8">
                    <ComboBoxItem Tag="Hourly" Content="@hourly@"/>
                    <ComboBoxItem Tag="Daily" Content="@daily@"/>
                    <ComboBoxItem x:Name="Weekly" Tag="Weekly" Content="@weekly@"/>
                  </ComboBox>
                  <Label Margin="0,0,8,8" Target="{Binding ElementName=Day}" Content="@day@"/>
                  <ComboBox x:Name="Day" Margin="0,0,0,8" IsEnabled="{Binding IsSelected, ElementName=Weekly}"/>
                </WrapPanel>
                <WrapPanel>
                  <Label Content="@time@"/>
                  <ComboBox x:Name="Hour" AutomationProperties.Name="@hour@"/>
                  <TextBlock Margin="4,0" VerticalAlignment="Center" Text=":"/>
                  <ComboBox x:Name="Minute" AutomationProperties.Name="@minute@"/>
                </WrapPanel>
                <WrapPanel Margin="0,8">
                  <Label Target="{Binding ElementName=Keep}" Content="@keep@"/>
                  <TextBox x:Name="Keep" Width="50" MaxLength="4" Text="14"/>
                </WrapPanel>
                <WrapPanel>
                  <Button x:Name="Schedule" Content="@register@"/>
                  <Button x:Name="Unschedule" Content="@unregister@"/>
                </WrapPanel>
              </StackPanel>
            </GroupBox>
          </UniformGrid>
        </StackPanel>
      </TabItem>
    </TabControl>

    <CheckBox x:Name="CloseEdge" Grid.Row="2" Margin="0,10" Content="@closeEdge@"/>
    <RichTextBox x:Name="Log" Grid.Row="3" IsReadOnly="True" VerticalScrollBarVisibility="Auto" Background="White" Foreground="#1F1F1F"
                 FontFamily="Consolas, Malgun Gothic" FontSize="12" Padding="4" AutomationProperties.Name="@log@">
      <RichTextBox.Resources><Style TargetType="Paragraph"><Setter Property="Margin" Value="0"/></Style></RichTextBox.Resources>
    </RichTextBox>
    <DockPanel Grid.Row="4" Margin="0,8,0,0">
      <ProgressBar x:Name="Progress" DockPanel.Dock="Right" Width="140" Height="12"/>
      <TextBlock x:Name="State" TextTrimming="CharacterEllipsis" AutomationProperties.LiveSetting="Polite"/>
    </DockPanel>
  </Grid>
</Window>
'@

# 배율이 높은 작은 화면에서 창이 화면 밖으로 나가지 않게 합니다.
$window.Height = [Math]::Min($window.Height, [Windows.SystemParameters]::WorkArea.Height)

$ui = @{}
foreach ($name in 'AdminBar', 'Elevate', 'Tabs', 'ApplyParts', 'Groups', 'AllowUpdate', 'Status', 'Apply', 'Revert', 'Engines', 'Custom',
    'DefaultEngine', 'Mandatory', 'Search', 'SearchReset', 'BackupRoot', 'Browse', 'PasswordCsv', 'Backup', 'Backups', 'RestoreParts',
    'RestorePolicies', 'RestoreBackground', 'Restore', 'Interval', 'Day', 'Hour', 'Minute', 'Keep', 'Schedule', 'Unschedule',
    'CloseEdge', 'Log', 'Progress', 'State') {
    $ui[$name] = $window.FindName($name)
}

function Show-Message { param([string]$Message) [void][Windows.MessageBox]::Show($window, $Message, $window.Title) }

# 질문 창을 띄우고 답을 돌려줍니다. 취소하면 $null 입니다.
function Show-Prompt {
    param([string]$Raw, [bool]$Secure, [string]$Context)
    $confirm = $Raw -match '\(y/N\)$'
    $dialog = New-Window @'
<Window xmlns="http://schemas.microsoft.com/winfx/2006/xaml/presentation" xmlns:x="http://schemas.microsoft.com/winfx/2006/xaml"
        Title="Edge Debloat" Width="620" SizeToContent="Height" ResizeMode="NoResize" ShowInTaskbar="False" WindowStartupLocation="CenterOwner"
        FontFamily="Segoe UI, Malgun Gothic" FontSize="13">
  <StackPanel Margin="16">
    <TextBlock x:Name="Message" TextWrapping="Wrap"/>
    <TextBox x:Name="Context" Margin="0,12,0,0" MaxHeight="260" IsReadOnly="True" TextWrapping="Wrap" VerticalScrollBarVisibility="Auto"
             FontFamily="Consolas, Malgun Gothic" FontSize="12" AutomationProperties.Name="@log@"/>
    <PasswordBox x:Name="Password" Margin="0,12,0,0" Padding="2" AutomationProperties.LabeledBy="{Binding ElementName=Message}"/>
    <StackPanel Orientation="Horizontal" HorizontalAlignment="Right" Margin="0,16,0,0">
      <Button x:Name="Ok" MinWidth="80" Padding="14,5"/>
      <Button x:Name="Cancel" MinWidth="80" Padding="14,5" Margin="8,0,0,0" IsCancel="True"/>
    </StackPanel>
  </StackPanel>
</Window>
'@
    if ($window.IsVisible) { $dialog.Owner = $window }
    $dialog.FindName('Message').Text = Get-PromptText $Raw
    $dialog.FindName('Context').Text = $Context
    if (-not $Context) { $dialog.FindName('Context').Visibility = 'Collapsed' }
    $password = $dialog.FindName('Password')
    if ($Secure) { [void]$password.Focus() } else { $password.Visibility = 'Collapsed' }
    $ok = $dialog.FindName('Ok')
    $ok.Content = Get-Text $(if ($confirm) { 'yes' } else { 'ok' })
    $ok.IsDefault = -not $confirm
    $dialog.FindName('Cancel').Content = Get-Text $(if ($confirm) { 'no' } else { 'cancel' })
    $ok.Add_Click({ $dialog.DialogResult = $true })

    $accepted = $dialog.ShowDialog()
    if ($confirm) { if ($accepted) { return 'y' } else { return 'n' } }
    if (-not $accepted) { return $null }
    if ($Secure) { return $password.SecurePassword }
    ''
}

# =============================================================================
#  실행
# =============================================================================

# Edge-Debloat.ps1 은 별도 실행 공간에서 돌고, 그 안의 Read-Host 를 바꿔 질문을 이 창으로 넘깁니다.
$sync = [hashtable]::Synchronized(@{ Groups = @{}; Prompt = $null; Answer = $null; Answered = (New-Object Threading.AutoResetEvent $false); CancelText = (Get-Text 'cancelled') })
$worker = [runspacefactory]::CreateRunspace()
$worker.ApartmentState = 'STA'
$worker.ThreadOptions  = 'ReuseThread'
$worker.Open()
$worker.SessionStateProxy.SetVariable('GuiSync', $sync)

$run = @{ Ps = $null; Async = $null; Read = 0; Failed = $false; Cancelled = $false; Title = ''; Context = ''; Loaded = $false }

# 끝날 때까지 기다려도 되는 짧은 명령을 실행 공간에서 실행합니다.
function Invoke-Worker {
    param([string]$Script, $Argument)
    $ps = [powershell]::Create()
    $ps.Runspace = $worker
    try { $ps.AddScript($Script).AddArgument($Argument).Invoke() } finally { $ps.Dispose() }
}

[void](Invoke-Worker @'
function Read-Host {
    param([string]$Prompt, [switch]$AsSecureString)
    # 정책 분류는 창에서 이미 골랐으므로 묻지 않습니다.
    foreach ($group in $GuiSync.Groups.Keys) {
        if ($Prompt.StartsWith("$group (")) { return $(if ($GuiSync.Groups[$group]) { 'y' } else { 'n' }) }
    }
    $GuiSync.Prompt = @{ Raw = $Prompt; Secure = [bool]$AsSecureString }
    [void]$GuiSync.Answered.WaitOne()
    if ($null -eq $GuiSync.Answer) { throw $GuiSync.CancelText }
    $GuiSync.Answer
}
'@)

$LogColors = @{ Green = '#107C10'; DarkGray = '#6E6E6E'; Red = '#C42B1C'; Yellow = '#8A5000'; Cyan = '#005FB8' }

function Add-Log {
    param([string]$Text, [string]$Color)
    $line = New-Object Windows.Documents.Run $Text
    if ($LogColors[$Color]) { $line.Foreground = $LogColors[$Color] }
    if ($Color -eq 'Red') { $run.Failed = $true }
    $ui.Log.Document.Blocks.Add((New-Object Windows.Documents.Paragraph $line))
    $ui.Log.ScrollToEnd()
    $run.Context += "$Text`n"
}

function Start-Run {
    param([hashtable]$Params, [string]$Title)
    $run.Title   = $Title
    $run.Read    = 0
    $run.Failed  = $false
    $run.Cancelled = $false
    $run.Context = ''
    $ui.Log.Document.Blocks.Clear()
    $ui.Tabs.IsEnabled = $ui.CloseEdge.IsEnabled = $ui.Elevate.IsEnabled = $false
    $ui.Progress.IsIndeterminate = $true
    $ui.State.Text = (Get-Text 'running') -f $Title

    # 처음에는 점 소싱해, 정책 분류와 검색 엔진 목록, 백업 조회 함수를 실행 공간에 남깁니다.
    $call = if ($run.Loaded) { '&' } else { '.' }
    $run.Ps = [powershell]::Create()
    $run.Ps.Runspace = $worker
    [void]$run.Ps.AddScript("param(`$GuiFile, `$GuiParams) $call `$GuiFile @GuiParams").AddArgument($CliPath).AddArgument($Params)
    $run.Async = $run.Ps.BeginInvoke()
    $timer.Start()
}

# 실행 중 주기적으로 불려 출력, 질문, 종료를 처리합니다.
function Update-Run {
    # 출력을 빠뜨리지 않도록 상태를 먼저 읽고 출력을 옮깁니다.
    $finished = $run.Async.IsCompleted
    $prompt   = $sync.Prompt
    $records  = $run.Ps.Streams.Information
    while ($run.Read -lt $records.Count) {
        $message = $records[$run.Read].MessageData
        $run.Read++
        Add-Log $message.Message $message.ForegroundColor
    }
    if ($prompt) {
        $sync.Prompt = $null
        $context = $run.Context.Trim()
        $run.Context = ''
        $sync.Answer = $null
        try { $sync.Answer = Show-Prompt $prompt.Raw $prompt.Secure $context }
        finally {
            $run.Cancelled = $sync.Answer -in $null, 'n'
            [void]$sync.Answered.Set()
        }
    }
    elseif ($finished) { Complete-Run }
}

function Complete-Run {
    $timer.Stop()
    foreach ($record in $run.Ps.Streams.Error) { Add-Log "$record" 'Red' }
    try { [void]$run.Ps.EndInvoke($run.Async) } catch { Add-Log $_.Exception.GetBaseException().Message 'Red' }
    $run.Ps.Dispose()
    $run.Ps = $null

    if (-not $run.Loaded) { Initialize-Lists }
    if ($run.Loaded) { Update-Backups }
    $ui.Tabs.IsEnabled = $run.Loaded
    $ui.CloseEdge.IsEnabled = $ui.Elevate.IsEnabled = $true
    $ui.Progress.IsIndeterminate = $false
    $ui.State.Text = (Get-Text $(if ($run.Cancelled) { 'cancelledRun' } elseif ($run.Failed) { 'failed' } else { 'done' })) -f $run.Title
}

$timer = New-Object Windows.Threading.DispatcherTimer
$timer.Interval = [TimeSpan]::FromMilliseconds(100)
$timer.Add_Tick({ Update-Run })

# =============================================================================
#  입력
# =============================================================================

function Add-CheckBox {
    param($Panel, [string]$Tag, [string]$Label, [bool]$Checked)
    $box = New-Object Windows.Controls.CheckBox
    $box.Tag = $Tag
    $box.Content = $Label
    $box.IsChecked = $Checked
    [void]$Panel.Children.Add($box)
    $box
}

function Get-Checked { param($Panel) @($Panel.Children | Where-Object { $_.IsChecked } | ForEach-Object { $_.Tag }) }

function Initialize-Lists {
    $policies = $worker.SessionStateProxy.GetVariable('EdgePolicies')
    $presets  = $worker.SessionStateProxy.GetVariable('SearchPresets')
    if (-not $policies -or -not $presets) { return }
    foreach ($group in $policies.Keys) {
        $label = if ($Lang -eq 1 -and $GroupNames[$group]) { $GroupNames[$group] } else { $group }
        [void](Add-CheckBox $ui.Groups $group "$label ($($policies[$group].Count))" $true)
    }
    foreach ($engine in $presets.Keys) {
        $box = Add-CheckBox $ui.Engines $engine $engine $false
        $box.Add_Click({ Update-DefaultEngine })
    }
    $ui.BackupRoot.Text = $worker.SessionStateProxy.GetVariable('BackupRoot')
    $run.Loaded = $true
}

function Get-Engines { @(Get-Checked $ui.Engines) + @($ui.Custom.Text -split '\r?\n' | ForEach-Object { $_.Trim() } | Where-Object { $_ }) }

function Update-DefaultEngine {
    $selected = $ui.DefaultEngine.SelectedItem
    $engines  = @(Get-Engines)
    $ui.DefaultEngine.ItemsSource = $engines
    $ui.DefaultEngine.SelectedIndex = [Math]::Max(0, [Array]::IndexOf($engines, $selected))
}

# 최근 백업부터 표시하고, 명령줄처럼 pre-restore 가 아닌 가장 최근 백업을 기본으로 고릅니다.
function Update-Backups {
    $names = @(Invoke-Worker 'param($root) $BackupRoot = $root; Get-EdgeBackups | ForEach-Object { $_.Name }' $ui.BackupRoot.Text | ForEach-Object { "$_" })
    [Array]::Reverse($names)
    $ui.Backups.ItemsSource  = $names
    $ui.Backups.SelectedItem = $names | Where-Object { $_ -notlike '*-pre-restore' } | Select-Object -First 1
}

# 창의 입력을 Edge-Debloat.ps1 의 매개변수로 바꿉니다. 입력이 잘못됐으면 안내할 문구를 던집니다.
function Get-RunParams {
    param([string]$Action)
    $params = @{ Action = $Action }
    if ($Action -in 'Apply', 'Revert', 'Search', 'SearchReset', 'Restore' -and $ui.CloseEdge.IsChecked) { $params.CloseEdge = $true }
    if ($Action -in 'Status', 'Apply' -and $ui.AllowUpdate.IsChecked) { $params.AllowUpdate = $true }
    if ($Action -in 'Status', 'Backup', 'Restore', 'Schedule') { $params.BackupRoot = $ui.BackupRoot.Text }
    if ($Action -in 'Backup', 'Schedule' -and -not $ui.PasswordCsv.IsChecked) { $params.SkipPasswordCsv = $true }
    if ($Action -in 'Apply', 'Revert', 'Restore') {
        $params.Parts = @(Get-Checked $(if ($Action -eq 'Restore') { $ui.RestoreParts } else { $ui.ApplyParts }))
        if ($params.Parts.Count -eq 0) { throw (Get-Text 'noParts') }
    }
    switch ($Action) {
        'Search' {
            $params.SearchEngines = @(Get-Engines)
            if ($params.SearchEngines.Count -eq 0) { throw (Get-Text 'noEngines') }
            $params.DefaultSearch = $ui.DefaultEngine.SelectedItem
            $params.SearchPolicy  = if ($ui.Mandatory.IsChecked) { 'Mandatory' } else { 'Recommended' }
        }
        'Restore' {
            if (-not $ui.Backups.SelectedItem) { throw (Get-Text 'noBackup') }
            $params.BackupPath = Join-Path $ui.BackupRoot.Text $ui.Backups.SelectedItem
        }
        'Schedule' {
            if ($ui.Keep.Text -notmatch '^\d{1,4}$' -or [int]$ui.Keep.Text -gt 1000) { throw (Get-Text 'badKeep') }
            $params.Keep      = [int]$ui.Keep.Text
            $params.Interval  = $ui.Interval.SelectedItem.Tag
            $params.DayOfWeek = [DayOfWeek]$ui.Day.SelectedIndex
            $params.At        = "$($ui.Hour.SelectedItem):$($ui.Minute.SelectedItem)"
        }
    }
    $params
}

foreach ($day in [Globalization.CultureInfo]::CurrentUICulture.DateTimeFormat.DayNames) { [void]$ui.Day.Items.Add($day) }
foreach ($n in 0..23) { [void]$ui.Hour.Items.Add($n.ToString('00')) }
foreach ($n in 0..59) { [void]$ui.Minute.Items.Add($n.ToString('00')) }
$ui.Day.SelectedIndex = $ui.Minute.SelectedIndex = 0
$ui.Hour.SelectedIndex = 12

$isAdmin = (New-Object Security.Principal.WindowsPrincipal([Security.Principal.WindowsIdentity]::GetCurrent())).IsInRole('Administrators')
if ($isAdmin) { $ui.AdminBar.Visibility = 'Collapsed' }
else {
    foreach ($name in 'Apply', 'Revert', 'Search', 'SearchReset', 'RestorePolicies', 'RestoreBackground') { $ui[$name].IsEnabled = $false }
    $ui.RestorePolicies.IsChecked = $ui.RestoreBackground.IsChecked = $false
}

foreach ($action in 'Status', 'Apply', 'Revert', 'Search', 'SearchReset', 'Backup', 'Restore', 'Schedule', 'Unschedule') {
    $ui[$action].Tag = $action
    $ui[$action].Add_Click({
            try { $params = Get-RunParams $this.Tag } catch { Show-Message $_.Exception.Message; return }
            $sync.Groups = @{}
            foreach ($box in $ui.Groups.Children) { $sync.Groups[$box.Tag] = [bool]$box.IsChecked }
            Start-Run $params $this.Content
        })
}
$ui.Custom.Add_TextChanged({ Update-DefaultEngine })
$ui.Browse.Add_Click({
        $picker = New-Object Windows.Forms.FolderBrowserDialog
        $picker.SelectedPath = $ui.BackupRoot.Text
        if ($picker.ShowDialog() -eq 'OK') { $ui.BackupRoot.Text = $picker.SelectedPath; Update-Backups }
    })
$ui.Elevate.Add_Click({
        try { Start-Process powershell.exe -Verb RunAs -ArgumentList "-NoProfile -ExecutionPolicy Bypass -WindowStyle Hidden -File `"$PSCommandPath`"" }
        catch { return }   # UAC 창에서 취소한 경우
        $window.Close()
    })
# 정책이나 프로필을 바꾸는 도중에 끊기지 않게 합니다.
$window.Add_Closing({ if ($run.Ps) { $_.Cancel = $true; Show-Message (Get-Text 'busy') } })
$window.Dispatcher.Add_UnhandledException({ $_.Handled = $true; Show-Message $_.Exception.Message })
$window.Add_ContentRendered({ Start-Run @{ Action = 'Status' } (Get-Text 'status') })

# 점 소싱하면 창을 띄우지 않습니다(tests\Gui.Test.ps1).
if ($MyInvocation.InvocationName -eq '.') { return }

if (-not (Test-Path -LiteralPath $CliPath)) {
    [void][Windows.MessageBox]::Show(((Get-Text 'noCli') -f $CliPath), $window.Title)
    exit 1
}
try { [void]$window.ShowDialog() } finally { $worker.Dispose() }
