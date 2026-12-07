# ==============================================================================
# LingoRoad Cloud Build & Deploy Script (Backend + ML -> Google Cloud Run)
# ==============================================================================
# Cach dung:
#   .\deploy_cloud.ps1                   (Build & Deploy ca Backend va ML)
#   .\deploy_cloud.ps1 -Target backend   (Chi Build & Deploy Backend)
#   .\deploy_cloud.ps1 -Target ml        (Chi Build & Deploy ML)
#   .\deploy_cloud.ps1 -WithHosting      (Build & Deploy ca 2 + Firebase Hosting)
# Hoac chay truc tiep tren CMD:
#   deploy_cloud
#   deploy_cloud -Target backend
#   deploy_cloud -Target ml
# ==============================================================================

param(
    [ValidateSet("all", "backend", "ml")]
    [string]$Target = "all",
    [switch]$WithHosting,
    [string]$ProjectId = "lingoroad-7fb29",
    [string]$Region = "asia-southeast1",
    [string]$Repo = "lingoroad-repo",
    [string]$BackendService = "lingoroad-backend",
    [string]$MlService = "lingoroad-ml",
    [string]$HostingSite = "lingoroad-api"
)

$ErrorActionPreference = "Stop"
[Net.ServicePointManager]::SecurityProtocol = [Net.ServicePointManager]::SecurityProtocol -bor [Net.SecurityProtocolType]::Tls12

$ProjectRoot    = $PSScriptRoot
$MlDir          = Join-Path $ProjectRoot "apps\ml"
$OriginalDir    = Get-Location
$TotalStopwatch = [System.Diagnostics.Stopwatch]::StartNew()

function Resolve-ImageTag {
    param([string]$RepoRoot)
    $ts = Get-Date -Format "yyyyMMdd-HHmmss"
    $gitCmd = Get-Command "git" -ErrorAction SilentlyContinue
    if ($gitCmd) {
        $rawSha = (& $gitCmd.Source -C $RepoRoot rev-parse --short HEAD 2>$null | Out-String)
        if ($LASTEXITCODE -eq 0 -and -not [string]::IsNullOrWhiteSpace($rawSha)) {
            $sha = $rawSha.Trim()
            if ($sha -match '^[0-9a-fA-F]+$') {
                return "$ts-$sha"
            }
        }
    }
    return $ts
}

$ImageTag     = Resolve-ImageTag -RepoRoot $ProjectRoot
$BackendImage = "$Region-docker.pkg.dev/$ProjectId/$Repo/backend:$ImageTag"
$MlImage      = "$Region-docker.pkg.dev/$ProjectId/$Repo/ml:$ImageTag"

# Tinh tong so buoc de hien thi ro rang
$DeployBackend = ($Target -eq "all" -or $Target -eq "backend")
$DeployMl      = ($Target -eq "all" -or $Target -eq "ml")

$TotalSteps = 2 # Buoc 1: Kiem tra cong cu & cau hinh + Buoc cuoi: Kiem tra /health
if ($DeployBackend) { $TotalSteps += 2 }
if ($DeployMl)      { $TotalSteps += 2 }
if ($WithHosting)   { $TotalSteps += 1 }
$CurrentStep = 0

function Write-Banner {
    param([string]$Title)
    Write-Host ""
    Write-Host "==============================================================================" -ForegroundColor DarkCyan
    Write-Host "  $Title" -ForegroundColor Cyan
    Write-Host "==============================================================================" -ForegroundColor DarkCyan
}

function Start-Step {
    param([string]$Message)
    $script:CurrentStep++
    $ts = Get-Date -Format "HH:mm:ss"
    Write-Host ""
    Write-Host "------------------------------------------------------------------------------" -ForegroundColor DarkGray
    Write-Host "[$ts] [Buoc $script:CurrentStep/$script:TotalSteps] $Message" -ForegroundColor Yellow
    Write-Host "------------------------------------------------------------------------------" -ForegroundColor DarkGray
}

function Format-CmdArgumentList {
    param(
        [string]$Executable,
        [string[]]$Arguments
    )
    $parts = @('"' + ($Executable -replace '"', '\"') + '"')
    foreach ($arg in $Arguments) {
        $escaped = ($arg -replace '"', '\"')
        $parts += ('"' + $escaped + '"')
    }
    return ($parts -join ' ')
}

function Invoke-ExternalCommand {
    param(
        [string]$Executable,
        [string[]]$Arguments,
        [string]$StepName
    )
    $sw = [System.Diagnostics.Stopwatch]::StartNew()
    if ($Executable -match '\.(cmd|bat)$') {
        $cmdLine = Format-CmdArgumentList -Executable $Executable -Arguments $Arguments
        & cmd.exe /c $cmdLine
    } else {
        & $Executable @Arguments
    }
    $exitCode = $LASTEXITCODE
    $sw.Stop()

    if ($exitCode -ne 0) {
        Write-Host ""
        Write-Host "[LOI] Buoc '$StepName' that bai (exit code: $exitCode)." -ForegroundColor Red
        exit $exitCode
    }

    $elapsed = "{0:mm}m {0:ss}s" -f $sw.Elapsed
    Write-Host "[OK] Hoan thanh '$StepName' trong $elapsed." -ForegroundColor Green
}

function Resolve-GcloudPath {
    $cmd = Get-Command "gcloud" -ErrorAction SilentlyContinue
    if ($cmd) { return $cmd.Source }

    $fallbackPaths = @(
        "$env:LOCALAPPDATA\Google\Cloud SDK\google-cloud-sdk\bin\gcloud.cmd",
        "C:\Program Files (x86)\Google\Cloud SDK\google-cloud-sdk\bin\gcloud.cmd",
        "C:\Program Files\Google\Cloud SDK\google-cloud-sdk\bin\gcloud.cmd"
    )
    foreach ($p in $fallbackPaths) {
        if (Test-Path $p) { return $p }
    }
    return $null
}

function Get-CloudRunServiceUrl {
    param(
        [string]$GcloudBin,
        [string]$ServiceName,
        [string]$ProjectId,
        [string]$Region
    )
    $argsList = @(
        "run", "services", "describe", $ServiceName,
        "--project", $ProjectId,
        "--region", $Region,
        "--format", "value(status.url)"
    )
    if ($GcloudBin -match '\.(cmd|bat)$') {
        $cmdLine = Format-CmdArgumentList -Executable $GcloudBin -Arguments $argsList
        $rawUrl = (& cmd.exe /c $cmdLine | Out-String)
    } else {
        $rawUrl = (& $GcloudBin @argsList | Out-String)
    }
    if ($LASTEXITCODE -ne 0 -or [string]::IsNullOrWhiteSpace($rawUrl)) {
        Write-Host "  [LOI] Khong lay duoc URL cua service '$ServiceName' (exit code: $LASTEXITCODE)." -ForegroundColor Red
        return $null
    }
    return $rawUrl.Trim()
}

function Test-HealthEndpoint {
    param(
        [string]$Label,
        [string]$Url,
        [int]$MaxAttempts = 3,
        [int]$DelaySeconds = 5
    )
    Write-Host "  -> Kiem tra $Label ($Url)..." -ForegroundColor Cyan
    for ($attempt = 1; $attempt -le $MaxAttempts; $attempt++) {
        try {
            $resp = Invoke-WebRequest -Uri $Url -UseBasicParsing -TimeoutSec 30
            if ($resp.StatusCode -ge 200 -and $resp.StatusCode -lt 300) {
                Write-Host "     [OK] HTTP $($resp.StatusCode): $($resp.Content)" -ForegroundColor Green
                return $true
            }
            Write-Host "     [CANH BAO] Lan $attempt/$MaxAttempts - HTTP $($resp.StatusCode)" -ForegroundColor Yellow
        } catch {
            Write-Host "     [CANH BAO] Lan $attempt/$MaxAttempts - Chua truy cap duoc /health ($($_.Exception.Message))" -ForegroundColor Yellow
        }

        if ($attempt -lt $MaxAttempts) {
            Start-Sleep -Seconds $DelaySeconds
        }
    }

    Write-Host "     [LOI] Healthcheck that bai sau $MaxAttempts lan thu cho $Label." -ForegroundColor Red
    return $false
}

try {
    Write-Banner "LINGOROAD CLOUD DEPLOY | Project: $ProjectId | Region: $Region | Target: $($Target.ToUpper()) | Tag: $ImageTag"

    # --------------------------------------------------------------------------
    # Buoc 1: Kiem tra cong cu & file cau hinh
    # --------------------------------------------------------------------------
    Start-Step "Kiem tra gcloud CLI va file cau hinh cho project $ProjectId"

    $GcloudBin = Resolve-GcloudPath
    if (-not $GcloudBin) {
        Write-Host "[LOI] Khong tim thay gcloud CLI. Vui long cai dat Google Cloud SDK va mo lai terminal." -ForegroundColor Red
        exit 1
    }
    Write-Host "  -> Da tim thay gcloud: $GcloudBin" -ForegroundColor Gray

    if ($DeployBackend -and -not (Test-Path (Join-Path $ProjectRoot "cloudbuild.backend.yaml"))) {
        Write-Host "[LOI] Khong tim thay cloudbuild.backend.yaml tai $ProjectRoot" -ForegroundColor Red
        exit 1
    }
    if ($DeployMl -and -not (Test-Path (Join-Path $MlDir "cloudbuild.ml.yaml"))) {
        Write-Host "[LOI] Khong tim thay cloudbuild.ml.yaml tai $MlDir" -ForegroundColor Red
        exit 1
    }

    $Substitutions = "_REGION=$Region,_REPO=$Repo,_IMAGE_TAG=$ImageTag"

    # --------------------------------------------------------------------------
    # BACKEND: Build & Deploy
    # --------------------------------------------------------------------------
    if ($DeployBackend) {
        Start-Step "Build Docker image Backend (Cloud Build -> $BackendImage)"
        Set-Location $ProjectRoot
        Invoke-ExternalCommand -Executable $GcloudBin -Arguments @(
            "builds", "submit",
            "--project", $ProjectId,
            "--config", "cloudbuild.backend.yaml",
            "--substitutions", $Substitutions,
            "."
        ) -StepName "Build Backend image"

        Start-Step "Deploy Backend len Cloud Run ($BackendService)"
        Invoke-ExternalCommand -Executable $GcloudBin -Arguments @(
            "run", "deploy", $BackendService,
            "--project", $ProjectId,
            "--image", $BackendImage,
            "--region", $Region,
            "--platform", "managed",
            "--quiet"
        ) -StepName "Deploy Backend len Cloud Run"
    }

    # --------------------------------------------------------------------------
    # ML: Build & Deploy
    # --------------------------------------------------------------------------
    if ($DeployMl) {
        Start-Step "Build Docker image ML (Cloud Build -> $MlImage)"
        Set-Location $MlDir
        Invoke-ExternalCommand -Executable $GcloudBin -Arguments @(
            "builds", "submit",
            "--project", $ProjectId,
            "--config", "cloudbuild.ml.yaml",
            "--substitutions", $Substitutions,
            "."
        ) -StepName "Build ML image"

        Start-Step "Deploy ML len Cloud Run ($MlService)"
        Invoke-ExternalCommand -Executable $GcloudBin -Arguments @(
            "run", "deploy", $MlService,
            "--project", $ProjectId,
            "--image", $MlImage,
            "--region", $Region,
            "--platform", "managed",
            "--quiet"
        ) -StepName "Deploy ML len Cloud Run"
    }

    # --------------------------------------------------------------------------
    # FIREBASE HOSTING (tuy chon)
    # --------------------------------------------------------------------------
    if ($WithHosting) {
        Start-Step "Deploy Firebase Hosting (firebase deploy --only hosting)"
        Set-Location $ProjectRoot
        $FirebaseCmd = Get-Command "firebase" -ErrorAction SilentlyContinue
        if (-not $FirebaseCmd) {
            Write-Host "[LOI] Khong tim thay firebase CLI trong PATH." -ForegroundColor Red
            exit 1
        }
        Invoke-ExternalCommand -Executable $FirebaseCmd.Source -Arguments @(
            "deploy", "--only", "hosting", "--project", $ProjectId, "--non-interactive"
        ) -StepName "Deploy Firebase Hosting"
    }

    # --------------------------------------------------------------------------
    # Buoc cuoi: Kiem tra /health cua cac service vua deploy
    # --------------------------------------------------------------------------
    Start-Step "Kiem tra trang thai /health tren server"
    $HealthCheckFailed = $false

    if ($DeployBackend) {
        $backendUrl = Get-CloudRunServiceUrl -GcloudBin $GcloudBin -ServiceName $BackendService -ProjectId $ProjectId -Region $Region
        if ($backendUrl) {
            if (-not (Test-HealthEndpoint -Label "Backend (Cloud Run)" -Url "$backendUrl/health")) {
                $HealthCheckFailed = $true
            }
        } else {
            $HealthCheckFailed = $true
        }

        if (-not (Test-HealthEndpoint -Label "Backend (Firebase)" -Url "https://$HostingSite.web.app/health")) {
            $HealthCheckFailed = $true
        }
    }

    if ($DeployMl) {
        $mlUrl = Get-CloudRunServiceUrl -GcloudBin $GcloudBin -ServiceName $MlService -ProjectId $ProjectId -Region $Region
        if ($mlUrl) {
            if (-not (Test-HealthEndpoint -Label "ML Service (Cloud Run)" -Url "$mlUrl/health")) {
                $HealthCheckFailed = $true
            }
        } else {
            $HealthCheckFailed = $true
        }
    }

    $TotalStopwatch.Stop()
    $totalElapsed = "{0:mm}m {0:ss}s" -f $TotalStopwatch.Elapsed

    if ($HealthCheckFailed) {
        Write-Banner "DEPLOY HOAN TAT NHUNG CO LOI HEALTHCHECK! Tong thoi gian: $totalElapsed"
        exit 1
    }

    Write-Banner "HOAN TAT DEPLOY THANH CONG! Tong thoi gian: $totalElapsed"
}
finally {
    Set-Location $OriginalDir
}
