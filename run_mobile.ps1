param(
    [Parameter(Position = 0)][Alias('Env')][string]$Environment = '',
    [Alias('e')][switch]$emu,
    [Alias('d')][string]$device = '',
    [Alias('c')][switch]$clean,
    [switch]$prod,
    [switch]$staging,
    [switch]$dev,
    [string]$ApiBaseUrl = '',
    [string]$FirebaseConfig = '',
    [string]$GoogleServerClientId = '',
    [Parameter(ValueFromRemainingArguments = $true)][string[]]$extraArgs
)
$ErrorActionPreference = 'Stop'
if (Test-Path Variable:\PSNativeCommandUseErrorActionPreference) {
    $PSNativeCommandUseErrorActionPreference = $false
}

# Handle Flutter flags passed as first argument (e.g. .\run_mobile.ps1 --profile)
if ($Environment -and $Environment.StartsWith('-')) {
    $extraArgs = @($Environment) + @($extraArgs)
    $Environment = ''
}

$switchEnvs = @()
if ($dev) { $switchEnvs += 'dev' }
if ($staging) { $switchEnvs += 'staging' }
if ($prod) { $switchEnvs += 'prod' }
if ($switchEnvs.Count -gt 1) {
    throw "Chi duoc chon mot moi truong (-dev, -staging, hoac -prod)."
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

$defaultApiUrls = @{
    'dev'     = 'http://10.0.2.2:3000'
    'staging' = 'https://lingoroad-api-staging.web.app'
    'prod'    = 'https://lingoroad-api.web.app'
}
if ([string]::IsNullOrWhiteSpace($ApiBaseUrl)) {
    $ApiBaseUrl = $defaultApiUrls[$Environment]
}

$mobileDirectory = Join-Path $PSScriptRoot 'apps\mobile'
if (-not (Test-Path -LiteralPath (Join-Path $mobileDirectory 'pubspec.yaml'))) {
    throw 'Khong tim thay apps/mobile/pubspec.yaml.'
}
$sdkCandidates = @($env:ANDROID_HOME, $env:ANDROID_SDK_ROOT, (Join-Path $env:LOCALAPPDATA 'Android\Sdk')) | Where-Object { $_ -and (Test-Path -LiteralPath $_) }
$sdkDirectory = $sdkCandidates | Select-Object -First 1
$adbTool = if ($sdkDirectory -and (Test-Path -LiteralPath (Join-Path $sdkDirectory 'platform-tools\adb.exe'))) { Join-Path $sdkDirectory 'platform-tools\adb.exe' } else { (Get-Command adb.exe -ErrorAction Stop).Source }

function Get-DemoAndroidDevices {
    $previousPreference = $ErrorActionPreference
    $ErrorActionPreference = 'SilentlyContinue'
    try {
        @(& $adbTool devices 2>&1 | ForEach-Object {
            if ($_ -match '^([^\s]+)\s+device$') { $Matches[1] }
        })
    } finally {
        $ErrorActionPreference = $previousPreference
    }
}

function Test-IsAndroidAvd {
    param(
        [string]$Adb,
        [string]$Serial
    )
    if ($Serial -notlike 'emulator-*') { return $false }
    $hardware = ((& $Adb -s $Serial shell getprop ro.hardware 2>$null) | Out-String).Trim().ToLowerInvariant()
    $hvPlatform = ((& $Adb -s $Serial shell getprop ro.build.hv.platform 2>$null) | Out-String).Trim().ToLowerInvariant()
    if ($hvPlatform -eq 'vbox') { return $false }
    return $hardware -in @('ranchu', 'goldfish')
}

function Get-AndroidDeviceDisplayName {
    param(
        [string]$Adb,
        [string]$Serial
    )
    if (Test-IsAndroidAvd -Adb $Adb -Serial $Serial) {
        $avdName = ((& $Adb -s $Serial shell getprop ro.boot.qemu.avd_name 2>$null) | Out-String).Trim()
        if (-not $avdName) {
            $avdName = ((& $Adb -s $Serial shell getprop ro.kernel.qemu.avd_name 2>$null) | Out-String).Trim()
        }
        $model = ((& $Adb -s $Serial shell getprop ro.product.model 2>$null) | Out-String).Trim()
        if ($avdName -and $model) { return "$avdName ($model) [$Serial]" }
        if ($avdName) { return "$avdName [$Serial]" }
        if ($model) { return "$model [$Serial]" }
        return $Serial
    }
    $manufacturer = ((& $Adb -s $Serial shell getprop ro.product.manufacturer 2>$null) | Out-String).Trim()
    $deviceModel = ((& $Adb -s $Serial shell getprop ro.product.model 2>$null) | Out-String).Trim()
    $friendlyName = (@($manufacturer, $deviceModel) | Where-Object { $_ }) -join ' '
    if ($friendlyName) { return "$friendlyName [$Serial]" }
    return $Serial
}

$onlineDevices = @(Get-DemoAndroidDevices)
if ($emu -and -not ($onlineDevices | Where-Object { $_ -like 'emulator-*' })) {
    $emulatorTool = Join-Path $sdkDirectory 'emulator\emulator.exe'
    if (-not (Test-Path -LiteralPath $emulatorTool)) { throw 'Chua cai Android Emulator. Xem docs/first-demo.md.' }
    $availableAvds = @(& $emulatorTool -list-avds)
    $avdName = if ($availableAvds -contains 'LingoRoad_Demo_API35') { 'LingoRoad_Demo_API35' } else { $availableAvds | Select-Object -First 1 }
    if (-not $avdName) { throw 'Chua co AVD. Xem docs/first-demo.md.' }
    Start-Process -FilePath $emulatorTool -ArgumentList @('-avd', $avdName, '-no-snapshot-load') -WindowStyle Hidden | Out-Null
    $bootTimer = [System.Diagnostics.Stopwatch]::StartNew()
    $booted = $false
    while ($bootTimer.Elapsed.TotalSeconds -lt 180) {
        $onlineDevices = @(Get-DemoAndroidDevices)
        $emulatorDevice = $onlineDevices | Where-Object { $_ -like 'emulator-*' } | Select-Object -First 1
        if ($emulatorDevice -and ((& $adbTool -s $emulatorDevice shell getprop sys.boot_completed 2>&1) -join '').Trim() -eq '1') { $booted = $true; break }
        Start-Sleep -Seconds 2
    }
    if (-not $booted) { throw 'May ao chua khoi dong xong trong 180 giay.' }
}
$onlineDevices = @(Get-DemoAndroidDevices)
if (-not $device) {
    if ($emu) { $device = $onlineDevices | Where-Object { $_ -like 'emulator-*' } | Select-Object -First 1 }
    elseif ($onlineDevices.Count -eq 1) { $device = $onlineDevices[0] }
    else { throw 'Chi dinh -device <adb-id> hoac -emu de chon thiet bi.' }
}
if (-not $device) { throw 'Khong co thiet bi Android san sang.' }
$firebaseArguments = @()
if (-not $FirebaseConfig) {
    $envFirebaseConfig = Join-Path $mobileDirectory "firebase-config.$Environment.json"
    $localFirebaseConfig = Join-Path $mobileDirectory 'firebase-config.local.json'
    if (Test-Path -LiteralPath $envFirebaseConfig) {
        $FirebaseConfig = $envFirebaseConfig
    } elseif ($Environment -eq 'dev' -and (Test-Path -LiteralPath $localFirebaseConfig)) {
        $FirebaseConfig = $localFirebaseConfig
    }
}
if ($FirebaseConfig) {
    $FirebaseConfig = (Resolve-Path -LiteralPath $FirebaseConfig).Path
    $firebaseSettings = Get-Content -LiteralPath $FirebaseConfig -Raw | ConvertFrom-Json
    $firebaseArguments = @("--dart-define-from-file=$FirebaseConfig")
    if ($Environment -eq 'dev' -and $firebaseSettings.FIREBASE_AUTH_EMULATOR_HOST) {
        $authEmulator = [uri]("http://" + $firebaseSettings.FIREBASE_AUTH_EMULATOR_HOST)
        if ($authEmulator.Host -in @('127.0.0.1', 'localhost')) {
            & $adbTool -s $device reverse "tcp:$($authEmulator.Port)" "tcp:$($authEmulator.Port)"
            if ($LASTEXITCODE -ne 0) { throw 'ADB reverse cho Firebase Auth Emulator that bai.' }
        }
    }
}

if (-not (Test-IsAndroidAvd -Adb $adbTool -Serial $device) -and $ApiBaseUrl -eq 'http://10.0.2.2:3000') {
    & $adbTool -s $device reverse tcp:3000 tcp:3000
    if ($LASTEXITCODE -ne 0) { throw 'ADB reverse that bai.' }
    $ApiBaseUrl = 'http://127.0.0.1:3000'
}

$deviceDisplayName = Get-AndroidDeviceDisplayName -Adb $adbTool -Serial $device
Write-Host ''
Write-Host '==================================================' -ForegroundColor Cyan
Write-Host '  LingoRoad Mobile Runner' -ForegroundColor Cyan
Write-Host '==================================================' -ForegroundColor Cyan
Write-Host "  Moi truong : $Environment" -ForegroundColor Green
Write-Host "  API URL    : $ApiBaseUrl" -ForegroundColor Yellow
Write-Host "  Thiet bi   : $deviceDisplayName" -ForegroundColor White
Write-Host '==================================================' -ForegroundColor Cyan
Write-Host ''

Push-Location $mobileDirectory
try {
    if ($clean) { & flutter.bat clean; if ($LASTEXITCODE -ne 0) { throw 'flutter clean that bai' } }
    & flutter.bat pub get
    if ($LASTEXITCODE -ne 0) { throw 'flutter pub get that bai' }
    $flutterArguments = @('run', '-d', $device) + $firebaseArguments + @("--dart-define=APP_ENV=$Environment", "--dart-define=API_BASE_URL=$ApiBaseUrl")
    if ($GoogleServerClientId) { $flutterArguments += "--dart-define=GOOGLE_SERVER_CLIENT_ID=$GoogleServerClientId" }
    if ($extraArgs) { $flutterArguments += $extraArgs }
    & flutter.bat @flutterArguments
    if ($LASTEXITCODE -ne 0) { throw 'Flutter khong chay duoc.' }
}
finally { Pop-Location }
