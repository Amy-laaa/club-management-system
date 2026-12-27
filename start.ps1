$ErrorActionPreference = 'Stop'
$jar = Join-Path $PSScriptRoot 'release/club-management.jar'
if (-not (Test-Path -LiteralPath $jar)) { throw "Missing release/club-management.jar" }
if (-not $env:DB_USER) { $env:DB_USER = 'root' }
if (-not $env:DB_NAME) { $env:DB_NAME = 'club_db_v2' }
if (-not $env:SERVER_PORT) { $env:SERVER_PORT = '8080' }
$promptUser = -not (Test-Path Env:DB_PASSWORD)
try {
    if ($promptUser) {
        $password = Read-Host "MySQL password for $env:DB_USER" -AsSecureString
        $env:DB_PASSWORD = [System.Net.NetworkCredential]::new('', $password).Password
    }
    Write-Host "Using database $env:DB_NAME. After startup, open http://127.0.0.1:$env:SERVER_PORT/"
    & java -jar $jar
} finally {
    if ($promptUser) { Remove-Item -LiteralPath Env:DB_PASSWORD -ErrorAction SilentlyContinue }
}
