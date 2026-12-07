param([switch]$Setup, [switch]$BackendOnly, [switch]$Test)
$ErrorActionPreference = 'Stop'
if ($Setup) { & (Join-Path $PSScriptRoot 'scripts\setup-demo.ps1') }
. (Join-Path $PSScriptRoot 'scripts\demo-environment.ps1')
Start-DemoDatabase
Set-DemoEnvironment -Test:$Test
if ($Test) {
    Push-Location (Join-Path $PSScriptRoot 'apps\backend')
    try { & npm.cmd run test:e2e -- --runInBand; if ($LASTEXITCODE -ne 0) { throw 'E2E thất bại' } }
    finally { Pop-Location }
    exit
}
Push-Location (Join-Path $PSScriptRoot 'apps\backend')
try { & npm.cmd run build; if ($LASTEXITCODE -ne 0) { throw 'Backend build thất bại' } }
finally { Pop-Location }
if ($BackendOnly) {
    & node.exe (Join-Path $PSScriptRoot 'apps\backend\dist\main.js')
    exit
}
$demoDirectory = Join-Path $PSScriptRoot '.demo'
New-Item -ItemType Directory -Path $demoDirectory -Force | Out-Null

function Resolve-MlPythonExecutable {
    $mlDir = Join-Path $PSScriptRoot 'apps\ml'
    $venvPython = Join-Path $mlDir '.venv\Scripts\python.exe'
    $candidates = @()
    if (Test-Path -LiteralPath $venvPython) {
        $candidates += $venvPython
    }
    foreach ($cmdName in @('python.exe', 'python', 'python3.exe', 'python3')) {
        $cmd = Get-Command $cmdName -CommandType Application -ErrorAction SilentlyContinue | Select-Object -First 1
        if ($cmd) { $candidates += $cmd.Source }
    }
    $prevErrorAction = $ErrorActionPreference
    try {
        $ErrorActionPreference = 'Continue'
        foreach ($pythonPath in ($candidates | Select-Object -Unique)) {
            try {
                & $pythonPath -c "import uvicorn, fastapi" *> $null
                if ($LASTEXITCODE -eq 0) { return $pythonPath }
            } catch {
                continue
            }
        }
    } finally {
        $ErrorActionPreference = $prevErrorAction
    }
    return $null
}

function Test-MlServiceHealthy {
    try {
        return ((Invoke-RestMethod -Uri 'http://127.0.0.1:8001/health' -TimeoutSec 2).status -eq 'ok')
    } catch {
        return $false
    }
}

$mlProcess = $null
$backendProcess = $null
try {
    if (-not (Test-MlServiceHealthy)) {
        if (-not (Get-NetTCPConnection -LocalPort 8001 -State Listen -ErrorAction SilentlyContinue)) {
            $mlPython = Resolve-MlPythonExecutable
            if (-not $mlPython) {
                throw 'Không tìm thấy Python có uvicorn/fastapi để khởi chạy ML service (cổng 8001). Hãy cài thư viện theo run_ml.ps1.'
            }
            $mlProcess = Start-Process -FilePath $mlPython -ArgumentList '-m uvicorn lingoroad_ml.serving.app:app --host 127.0.0.1 --port 8001' -WorkingDirectory (Join-Path $PSScriptRoot 'apps\ml') -RedirectStandardOutput (Join-Path $demoDirectory 'ml.log') -RedirectStandardError (Join-Path $demoDirectory 'ml-error.log') -WindowStyle Hidden -PassThru
        }
        $mlReady = $false
        for ($attempt = 0; $attempt -lt 120; $attempt++) {
            if ($mlProcess -and $mlProcess.HasExited) { throw 'ML service dừng. Xem .demo/ml-error.log.' }
            if (Test-MlServiceHealthy) { $mlReady = $true; break }
            Start-Sleep -Milliseconds 500
        }
        if (-not $mlReady) { throw 'ML service chưa sẵn sàng ở cổng 8001. Xem .demo/ml-error.log.' }
    }

    $backendProcess = Start-Process -FilePath (Get-Command node.exe).Source -ArgumentList 'dist/main.js' -WorkingDirectory (Join-Path $PSScriptRoot 'apps\backend') -RedirectStandardOutput (Join-Path $demoDirectory 'backend.log') -RedirectStandardError (Join-Path $demoDirectory 'backend-error.log') -WindowStyle Hidden -PassThru
    $ready = $false
    for ($attempt = 0; $attempt -lt 30; $attempt++) {
        if ($backendProcess.HasExited) { throw 'Backend dừng. Xem .demo/backend-error.log.' }
        try { $null = Invoke-RestMethod -Uri 'http://127.0.0.1:3000/health'; $ready = $true; break }
        catch { Start-Sleep -Milliseconds 500 }
    }
    if (-not $ready) { throw 'Backend chưa sẵn sàng ở cổng 3000.' }
    & (Join-Path $PSScriptRoot 'run_mobile.ps1') -emu
} finally {
    if ($backendProcess -and -not $backendProcess.HasExited) { Stop-Process -Id $backendProcess.Id -ErrorAction SilentlyContinue }
    if ($mlProcess -and -not $mlProcess.HasExited) { Stop-Process -Id $mlProcess.Id -ErrorAction SilentlyContinue }
}
