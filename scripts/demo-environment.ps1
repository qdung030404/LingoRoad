$ErrorActionPreference = 'Stop'
$DemoProjectRoot = Split-Path $PSScriptRoot -Parent

function Get-DemoSettings {
    $settingsPath = Join-Path $DemoProjectRoot '.demo\settings.json'
    if (-not (Test-Path -LiteralPath $settingsPath)) {
        throw 'Chưa có cấu hình demo. Chạy .\scripts\setup-demo.ps1 trước.'
    }
    return Get-Content -LiteralPath $settingsPath -Raw | ConvertFrom-Json
}

function Get-DotEnvValue {
    param(
        [Parameter(Mandatory = $true)][string]$FilePath,
        [Parameter(Mandatory = $true)][string]$Key
    )
    if (-not (Test-Path -LiteralPath $FilePath -PathType Leaf)) {
        return $null
    }
    foreach ($rawLine in [System.IO.File]::ReadAllLines($FilePath)) {
        $line = $rawLine.Trim()
        if (-not $line -or $line.StartsWith('#')) { continue }
        if ($line.StartsWith('export ')) {
            $line = $line.Substring(7).TrimStart()
        }
        $eqIndex = $line.IndexOf('=')
        if ($eqIndex -le 0) { continue }
        if ($line.Substring(0, $eqIndex).Trim() -ne $Key) { continue }
        $value = $line.Substring($eqIndex + 1).Trim()
        if ($value.Length -ge 2 -and (
            ($value.StartsWith('"') -and $value.EndsWith('"')) -or
            ($value.StartsWith("'") -and $value.EndsWith("'"))
        )) {
            $value = $value.Substring(1, $value.Length - 2)
        }
        return $value
    }
    return $null
}

function Resolve-DemoMlInternalToken {
    $backendEnvPath = Join-Path $DemoProjectRoot 'apps\backend\.env'
    $mlEnvPath = Join-Path $DemoProjectRoot 'apps\ml\.env'
    foreach ($candidate in @(
        (Get-DotEnvValue -FilePath $backendEnvPath -Key 'ML_INTERNAL_TOKEN'),
        (Get-DotEnvValue -FilePath $backendEnvPath -Key 'LINGOROAD_ML_INTERNAL_TOKEN'),
        (Get-DotEnvValue -FilePath $mlEnvPath -Key 'LINGOROAD_ML_INTERNAL_TOKEN'),
        (Get-DotEnvValue -FilePath $mlEnvPath -Key 'ML_INTERNAL_TOKEN'),
        $env:ML_INTERNAL_TOKEN,
        $env:LINGOROAD_ML_INTERNAL_TOKEN
    )) {
        if (-not [string]::IsNullOrWhiteSpace($candidate)) {
            return $candidate.Trim()
        }
    }
    return 'dev-internal-token'
}

function Set-DemoEnvironment {
    param([switch]$Test)
    $settings = Get-DemoSettings
    $mlInternalToken = Resolve-DemoMlInternalToken
    $env:DATABASE_URL = if ($Test) { $settings.TestDatabaseUrl } else { $settings.DatabaseUrl }
    $env:JWT_SECRET = $settings.JwtSecret
    $env:PORT = '3000'
    $env:NODE_ENV = if ($Test) { 'test' } else { 'development' }
    $env:ML_SERVICE_URL = 'http://127.0.0.1:8001'
    $env:ML_SERVICE_TIMEOUT_MS = '18000'
    $env:ML_INTERNAL_TOKEN = $mlInternalToken
    $env:LINGOROAD_ML_INTERNAL_TOKEN = $mlInternalToken
    $env:PLACEMENT_MEDIA_ROOT = Join-Path $DemoProjectRoot 'apps\backend\media\placement'
}

function Start-DemoDatabase {
    $settings = Get-DemoSettings
    $dataDirectory = Join-Path $DemoProjectRoot '.demo\postgres'
    if (-not (Test-Path -LiteralPath (Join-Path $dataDirectory 'PG_VERSION'))) {
        throw 'Chưa khởi tạo PostgreSQL demo. Chạy npm run demo:setup trước.'
    }
    $pgControl = Join-Path $settings.PostgresBin 'pg_ctl.exe'
    & $pgControl status -D $dataDirectory *> $null
    if ($LASTEXITCODE -ne 0) {
        & $pgControl start -D $dataDirectory -l (Join-Path $DemoProjectRoot '.demo\postgres.log') -o "-p $($settings.Port) -h 127.0.0.1" -w
        if ($LASTEXITCODE -ne 0) { throw 'Không thể chạy PostgreSQL demo ở cổng 55432.' }
    }
}
