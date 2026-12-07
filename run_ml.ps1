# ==============================================================================
# LingoRoad AI/ML Microservice Launcher Script (Python FastAPI)
# ==============================================================================

$ErrorActionPreference = 'Stop'
$ProjectRoot = $PSScriptRoot
$MlDir = Join-Path $ProjectRoot 'apps\ml'
$VenvPython = Join-Path $MlDir '.venv\Scripts\python.exe'
$VenvUvicorn = Join-Path $MlDir '.venv\Scripts\uvicorn.exe'

function Test-MlPythonDependencies {
    param([Parameter(Mandatory = $true)][string]$PythonPath)
    $prevErrorAction = $ErrorActionPreference
    try {
        $ErrorActionPreference = 'Continue'
        & $PythonPath -c "import uvicorn, fastapi" *> $null
        return ($LASTEXITCODE -eq 0)
    } catch {
        return $false
    } finally {
        $ErrorActionPreference = $prevErrorAction
    }
}

$UseVenvUvicorn = (Test-Path -LiteralPath $VenvPython) -and (Test-Path -LiteralPath $VenvUvicorn)
$SelectedPython = $null

if (-not $UseVenvUvicorn) {
    if ((Test-Path -LiteralPath $VenvPython) -and (Test-MlPythonDependencies -PythonPath $VenvPython)) {
        $SelectedPython = $VenvPython
    } else {
        foreach ($candidateName in @('python.exe', 'python', 'python3.exe', 'python3')) {
            $cmd = Get-Command $candidateName -CommandType Application -ErrorAction SilentlyContinue | Select-Object -First 1
            if (-not $cmd) { continue }
            if (Test-MlPythonDependencies -PythonPath $cmd.Source) {
                $SelectedPython = $cmd.Source
                Write-Host "[*] Khong tim thay virtualenv tai $MlDir\.venv; su dung Python he thong: $SelectedPython" -ForegroundColor Yellow
                break
            }
        }
    }
}

if (-not $UseVenvUvicorn -and -not $SelectedPython) {
    Write-Host "[!] Khong tim thay virtualenv tai: $MlDir\.venv va Python he thong thieu uvicorn/fastapi" -ForegroundColor Red
    Write-Host "[*] Vui long khoi tao virtualenv truoc khi chay:" -ForegroundColor Yellow
    Write-Host "    cd apps/ml"
    Write-Host "    python -m venv .venv"
    Write-Host "    .\.venv\Scripts\pip install -r requirements.txt"
    exit 1
}

Write-Host ">>> Khoi chay LingoRoad AI/ML Service tai: http://localhost:8001" -ForegroundColor Cyan
Push-Location $MlDir
try {
    if ($UseVenvUvicorn) {
        & $VenvUvicorn lingoroad_ml.serving.app:app --host 0.0.0.0 --port 8001 --reload @args
    } else {
        & $SelectedPython -m uvicorn lingoroad_ml.serving.app:app --host 0.0.0.0 --port 8001 --reload @args
    }
} finally {
    Pop-Location
}
