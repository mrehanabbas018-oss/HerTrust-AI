$ErrorActionPreference = 'Stop'
$projectRoot = Split-Path -Parent $PSScriptRoot
$configPath = Join-Path $projectRoot 'config/supabase.local.json'

if (-not (Test-Path -LiteralPath $configPath)) {
    throw 'Create config/supabase.local.json with SUPABASE_URL and SUPABASE_PUBLISHABLE_KEY.'
}
try {
    $config = Get-Content -LiteralPath $configPath -Raw | ConvertFrom-Json
} catch {
    throw 'The local Supabase configuration must contain valid JSON. Values have not been printed.'
}
$names = @($config.PSObject.Properties.Name)
if ($names.Count -ne 2 -or
    'SUPABASE_URL' -notin $names -or 'SUPABASE_PUBLISHABLE_KEY' -notin $names) {
    throw 'Only SUPABASE_URL and SUPABASE_PUBLISHABLE_KEY are allowed in this Flutter config. Keep Gemini and server secrets out.'
}
if ($config.SUPABASE_URL -isnot [string] -or
    $config.SUPABASE_PUBLISHABLE_KEY -isnot [string] -or
    [string]::IsNullOrWhiteSpace($config.SUPABASE_URL) -or
    [string]::IsNullOrWhiteSpace($config.SUPABASE_PUBLISHABLE_KEY)) {
    throw 'Fill both values in config/supabase.local.json locally, then rerun. Do not paste keys into chat.'
}
$clientUrl = $config.SUPABASE_URL.Trim()
$clientKey = $config.SUPABASE_PUBLISHABLE_KEY.Trim()
$parsedUrl = $null
if (-not [Uri]::TryCreate($clientUrl, [UriKind]::Absolute, [ref]$parsedUrl) -or
    $parsedUrl.Scheme -ne 'https' -or $parsedUrl.UserInfo -ne '' -or
    $parsedUrl.Query -ne '' -or $parsedUrl.Fragment -ne '') {
    throw 'SUPABASE_URL must be your HTTPS project URL, without credentials, a query, or a fragment.'
}
if (-not $clientKey.StartsWith('sb_publishable_') -or
    $clientKey -notmatch '^sb_publishable_[A-Za-z0-9_-]+$') {
    throw 'Use a Supabase publishable key beginning sb_publishable_. Never use a secret or service-role key.'
}
if ($clientUrl -ne $config.SUPABASE_URL -or $clientKey -ne $config.SUPABASE_PUBLISHABLE_KEY) {
    throw 'Remove leading/trailing whitespace from the local configuration values.'
}

# gradlew.bat echoes complete Dart defines when DEBUG is set. Disable that
# behavior for this invocation and redact both values from any remaining output.
$previousDebug = $env:DEBUG
$previousGradleOpts = $env:GRADLE_OPTS
$previousLocation = Get-Location
try {
    Remove-Item Env:DEBUG -ErrorAction SilentlyContinue
    $env:GRADLE_OPTS = "$previousGradleOpts -Dorg.gradle.project.android.builder.sdkDownload=false"
    Set-Location -LiteralPath $projectRoot
    # Native tools write harmless warnings to stderr. Preserve the actual exit
    # code instead of treating each stderr line as a PowerShell exception.
    $ErrorActionPreference = 'Continue'
    & flutter build apk --debug "--dart-define-from-file=$configPath" 2>&1 |
        ForEach-Object {
            $line = $_.ToString().Replace($clientKey, '[REDACTED]').Replace($clientUrl, '[REDACTED]')
            $line = $line -replace '(-Pdart-defines=)\S+', '$1[REDACTED]'
            Write-Output $line
        }
    $buildExitCode = $LASTEXITCODE
    $ErrorActionPreference = 'Stop'
    if ($buildExitCode -ne 0) { throw 'Configured debug APK build failed. See the redacted output above.' }
    $apk = Get-Item -LiteralPath (Join-Path $projectRoot 'build/app/outputs/flutter-apk/app-debug.apk')
    Write-Output "Configured debug APK: $($apk.FullName)"
    Write-Output "Size: $($apk.Length) bytes"
} finally {
    $env:DEBUG = $previousDebug
    $env:GRADLE_OPTS = $previousGradleOpts
    Set-Location -LiteralPath $previousLocation.Path
}
