[CmdletBinding()]
param([string]$EnginePath = '', [switch]$Render)
$ErrorActionPreference = 'Stop'
$root = Split-Path -Parent $PSScriptRoot
. (Join-Path $root 'launcher/Launcher.Core.ps1')
$paths = Get-CunPaths $root
if (-not $EnginePath) { $EnginePath = Find-CunEngine $paths }
if (-not $EnginePath) { Initialize-CunBundledEngine $paths | Out-Null; $EnginePath = Find-CunEngine $paths }
$engine = Get-CunEngineInfo $EnginePath '4.7'
if (-not $engine.Ready) { throw $engine.Message }
$testId = [guid]::NewGuid().ToString('N')
$testRoot = Join-Path $root ('.local/fudi-progress-test-' + $testId)
$source = Join-Path $root 'card-demo'
foreach ($file in (Get-ChildItem -LiteralPath $source -Recurse -File)) {
    $relative = $file.FullName.Substring($source.Length + 1)
    if ($relative -match '(^|\\)\.godot(\\|$)') { continue }
    $target = Join-Path $testRoot $relative
    [IO.Directory]::CreateDirectory((Split-Path -Parent $target)) | Out-Null
    [IO.File]::Copy($file.FullName, $target)
}
$configPath = Join-Path $testRoot 'project.godot'
$config = [IO.File]::ReadAllText($configPath).Replace('[application]', "[application]`nconfig/use_custom_user_dir=true`nconfig/custom_user_dir_name=`"Cun-Fudi-Progress-$testId`"")
$config += "`n[threading]`nworker_pool/max_threads=1`n"
[IO.File]::WriteAllText($configPath, $config, (New-Object Text.UTF8Encoding($false)))
Write-Output "Evidence: $testRoot"
function Invoke-ProgressCheck([string]$Name, [string[]]$EngineArgs) {
    $process = New-Object Diagnostics.Process
    $process.StartInfo.FileName = $EnginePath
    $process.StartInfo.Arguments = ($EngineArgs | ForEach-Object { ConvertTo-CunArgument $_ }) -join ' '
    $process.StartInfo.UseShellExecute = $false
    $process.StartInfo.CreateNoWindow = $true
    $process.StartInfo.RedirectStandardOutput = $true
    $process.StartInfo.RedirectStandardError = $true
    try {
        if (-not $process.Start()) { throw "$Name could not start Godot." }
        $stdout = $process.StandardOutput.ReadToEndAsync()
        $stderr = $process.StandardError.ReadToEndAsync()
        if (-not $process.WaitForExit(120000)) {
            $process.Kill()
            $process.WaitForExit()
            [IO.File]::WriteAllText((Join-Path $testRoot ($Name + '.log')), $stdout.Result + "`n" + $stderr.Result, [Text.Encoding]::UTF8)
            throw "$Name timed out; see $testRoot"
        }
        $output = $stdout.Result + "`n" + $stderr.Result
        $code = $process.ExitCode
    } finally { $process.Dispose() }
    $log = Join-Path $testRoot ($Name + '.log')
    [IO.File]::WriteAllText($log, $output, [Text.Encoding]::UTF8)
    if ($code -ne 0 -or $output -match '(?m)(SCRIPT ERROR:|ERROR:|Parse Error|^FAIL:|Leaked instance:|ObjectDB instances?.*leaked|resources? still in use|RID.*leaked)') { throw "$Name failed (exit $code). See $log" }
    if ($Name -ne 'import' -and $output -notmatch 'FUDI_PROGRESS_RESULT: \d+ checks, 0 failures') { throw "$Name exited without a complete successful report. See $log" }
    $output -split '\r?\n' | Where-Object { $_ -match 'FUDI_PROGRESS_(RESULT:|CAPTURE:|ENCOUNTER_REGION:)' } | Write-Output
}
Invoke-ProgressCheck 'import' @('--headless', '--path', $testRoot, '--editor', '--import', '--quit')
$checkArgs = @('--path', $testRoot, '--verbose', '--script', 'res://scripts/tests/fudi_progress_smoke.gd')
if (-not $Render) { $checkArgs = @('--headless') + $checkArgs }
Invoke-ProgressCheck 'progress' $checkArgs
Invoke-ProgressCheck 'relaunch' ($checkArgs + @('--', '--verify-relaunch'))
$closeConfig = $config.Replace(('Cun-Fudi-Progress-' + $testId), ('Cun-Fudi-Progress-Close-' + $testId))
[IO.File]::WriteAllText($configPath, $closeConfig, (New-Object Text.UTF8Encoding($false)))
Invoke-ProgressCheck 'window-close' ($checkArgs + @('--', '--save-on-close'))
Invoke-ProgressCheck 'continue-after-close' ($checkArgs + @('--', '--verify-close'))
Invoke-ProgressCheck 'discard-to-menu' ($checkArgs + @('--', '--discard-to-menu'))
Invoke-ProgressCheck 'discard-on-close' ($checkArgs + @('--', '--discard-on-close'))
Invoke-ProgressCheck 'defeat-on-close' ($checkArgs + @('--', '--defeat-on-close'))
Invoke-ProgressCheck 'continue-after-defeat' ($checkArgs + @('--', '--verify-defeat'))
foreach ($suite in @('main_quest', 'martial_arts', 'routes', 'field_events', 'interiors', 'water', 'pots', 'rewards', 'fire', 'lightning', 'wind', 'weapon', 'whirl',
        'terrace', 'connectivity', 'combo', 'hero_shadow', 'season', 'cycle', 'facade', 'fog', 'snow', 'camp_games', 'beasts', 'tide', 'regalia', 'ultimate',
        'boss_room', 'safe_zone', 'passers', 'harvest', 'minerals', 'gems', 'gem_cut', 'discard', 'guard_quake', 'status_icons', 'flowers', 'rituals', 'boss_cards', 'hotbar', 'stride', 'poise', 'resonance', 'charms', 'arena', 'companion', 'world_events', 'motion', 'codex', 'overhaul', 'phase4')) {
    $suiteConfig = $config.Replace("Cun-Fudi-Progress-$testId", "Cun-Fudi-Progress-$suite-$testId")
    [IO.File]::WriteAllText($configPath, $suiteConfig, (New-Object Text.UTF8Encoding($false)))
    $suiteArgs = $checkArgs -replace 'fudi_progress_smoke', "fudi_${suite}_smoke"
    Invoke-ProgressCheck $suite $suiteArgs
    if ($suite -eq 'phase4') { Invoke-ProgressCheck 'phase4-relaunch' ($suiteArgs + @('--', '--verify-relaunch')) }
    if ($suite -eq 'charms') { Invoke-ProgressCheck 'charms-relaunch' ($suiteArgs + @('--', '--verify-relaunch')) }
    if ($suite -eq 'martial_arts') { Invoke-ProgressCheck 'martial-relaunch' ($suiteArgs + @('--', '--verify-relaunch')) }
}
