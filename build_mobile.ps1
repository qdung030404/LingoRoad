param(
    [Parameter(Position = 0)][Alias('Env')][string]$Environment = '',
    [ValidateSet('apk', 'appbundle')][Alias('t')][string]$Target = 'apk',
    [Alias('c')][switch]$clean,
    [switch]$prod,
    [switch]$staging,
    [switch]$dev,
    [switch]$aab,
    [switch]$splitPerAbi,
    [string]$ApiBaseUrl = '',
    [string]$FirebaseConfig = '',
    [string]$GoogleServerClientId = '',
    [Parameter(ValueFromRemainingArguments = $true)][string[]]$extraArgs
)
$ErrorActionPreference = 'Stop'
if (Test-Path Variable:\PSNativeCommandUseErrorActionPreference) {
    $PSNativeCommandUseErrorActionPreference = $false
}

# Handle Flutter flags passed as first argument (e.g. .\build_mobile.ps1 --obfuscate)
if ($Environment -and $Environment.StartsWith('-')) {
    $extraArgs = @($Environment) + @($extraArgs)
    $Environment = ''
}

$switchEnvs = @()
if ($dev) { $switchEnvs += 'dev' }
if ($staging) { $switchEnvs += 'staging' }
if ($prod) { $switchEnvs += 'prod' }
if ($switchEnvs.Count -gt 1) {
    throw 'Chi duoc chon mot moi truong (-dev, -staging, hoac -prod).'
}
if ($switchEnvs.Count -eq 1) {
    if ($Environment -and $Environment.Trim().ToLowerInvariant() -ne $switchEnvs[0]) {
        throw "Xung dot moi truong: '$Environment' va '-$($switchEnvs[0])'."
    }
    $Environment = $switchEnvs[0]
}

if ([string]::IsNullOrWhiteSpace($Environment)) {
    $Environment = 'dev'
} else {
    $Environment = $Environment.Trim().ToLowerInvariant()
}

$supportedEnvironments = @('dev', 'staging', 'prod')
if ($Environment -notin $supportedEnvironments) {
    throw "Moi truong khong hop le: '$Environment'. Chi ho tro: $($supportedEnvironments -join ', ')."
}

if ($aab) {
    $Target = 'appbundle'
}

$defaultApiUrls = @{
    'dev'     = 'http://10.0.2.2:3000'
    'staging' = 'https://lingoroad-api-staging.web.app'
    'prod'    = 'https://lingoroad-api.web.app'
}
if ([string]::IsNullOrWhiteSpace($ApiBaseUrl)) {
    $ApiBaseUrl = $defaultApiUrls[$Environment]
}

if ($Environment -eq 'prod' -and $ApiBaseUrl -notmatch '^https://') {
    throw "Production API URL phai dung HTTPS: '$ApiBaseUrl'."
}

$mobileDirectory = Join-Path $PSScriptRoot 'apps\mobile'
if (-not (Test-Path -LiteralPath (Join-Path $mobileDirectory 'pubspec.yaml'))) {
    throw 'Khong tim thay apps/mobile/pubspec.yaml.'
}

$firebaseArguments = @()
if (-not $FirebaseConfig) {
    $envFirebaseConfig = Join-Path $mobileDirectory "firebase-config.$Environment.json"
    $localFirebaseConfig = Join-Path $mobileDirectory 'firebase-config.local.json'
    if (Test-Path -LiteralPath $envFirebaseConfig) {
        $FirebaseConfig = $envFirebaseConfig
    } elseif ($Environment -eq 'dev' -and (Test-Path -LiteralPath $localFirebaseConfig)) {
        $localSettings = Get-Content -LiteralPath $localFirebaseConfig -Raw | ConvertFrom-Json
        if (-not $localSettings.FIREBASE_AUTH_EMULATOR_HOST) {
            $FirebaseConfig = $localFirebaseConfig
        }
    }
}
if ($FirebaseConfig) {
    $FirebaseConfig = (Resolve-Path -LiteralPath $FirebaseConfig).Path
    $firebaseSettings = Get-Content -LiteralPath $FirebaseConfig -Raw | ConvertFrom-Json
    if ($firebaseSettings.FIREBASE_AUTH_EMULATOR_HOST) {
        throw 'Build release khong ho tro FIREBASE_AUTH_EMULATOR_HOST trong FirebaseConfig.'
    }
    $firebaseArguments = @("--dart-define-from-file=$FirebaseConfig")
}

$buildModeLabel = if ($Target -eq 'appbundle') { 'release (AAB / App Bundle)' } else { 'release (APK)' }

Write-Host ''
Write-Host '==================================================' -ForegroundColor Cyan
Write-Host '  LingoRoad Mobile Release Builder' -ForegroundColor Cyan
Write-Host '==================================================' -ForegroundColor Cyan
Write-Host "  Moi truong : $Environment" -ForegroundColor Green
Write-Host "  API URL    : $ApiBaseUrl" -ForegroundColor Yellow
Write-Host "  Dinh dang  : $buildModeLabel" -ForegroundColor White
if ($FirebaseConfig) {
    Write-Host "  Firebase   : $FirebaseConfig" -ForegroundColor Gray
}
Write-Host '==================================================' -ForegroundColor Cyan
Write-Host ''

Push-Location $mobileDirectory
try {
    if ($clean) {
        & flutter.bat clean
        if ($LASTEXITCODE -ne 0) { throw 'flutter clean that bai.' }
    }
    & flutter.bat pub get
    if ($LASTEXITCODE -ne 0) { throw 'flutter pub get that bai.' }

    $flutterArguments = @('build', $Target, '--release') + $firebaseArguments + @(
        "--dart-define=APP_ENV=$Environment",
        "--dart-define=API_BASE_URL=$ApiBaseUrl"
    )
    if ($Target -eq 'apk' -and $splitPerAbi) {
        $flutterArguments += '--split-per-abi'
    }
    if ($GoogleServerClientId) {
        $flutterArguments += "--dart-define=GOOGLE_SERVER_CLIENT_ID=$GoogleServerClientId"
    }
    if ($extraArgs) {
        $flutterArguments += $extraArgs
    }

    & flutter.bat @flutterArguments
    if ($LASTEXITCODE -ne 0) { throw 'Flutter build release that bai.' }

    Write-Host ''
    Write-Host '==================================================' -ForegroundColor Green
    Write-Host '  Build release thanh cong!' -ForegroundColor Green
    $outputFiles = if ($Target -eq 'appbundle') {
        Get-ChildItem -Path (Join-Path $mobileDirectory 'build\app\outputs\bundle\release') -Filter '*.aab' -ErrorAction SilentlyContinue
    } else {
        Get-ChildItem -Path (Join-Path $mobileDirectory 'build\app\outputs\flutter-apk') -Filter '*.apk' -ErrorAction SilentlyContinue |
            Where-Object { $_.Name -like '*release*' }
    }
    foreach ($file in $outputFiles) {
        $sizeMb = [math]::Round($file.Length / 1MB, 2)
        Write-Host "  File: $($file.FullName) ($sizeMb MB)" -ForegroundColor White
    }
    Write-Host '==================================================' -ForegroundColor Green
    Write-Host ''
}
finally { Pop-Location }
