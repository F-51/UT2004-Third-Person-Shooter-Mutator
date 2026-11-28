$ErrorActionPreference = 'Stop'
$gameRoot = Split-Path -Parent $PSScriptRoot
$system = Join-Path $gameRoot 'System'
$assetTool = Join-Path $PSScriptRoot 'Assets/Xelus/package_xelus.py'
$ucc = Join-Path $system 'UCC.exe'
$packageName = 'ThirdPersonShooter'
$package = Join-Path $system "$packageName.u"
if ((Split-Path -Leaf $PSScriptRoot) -ne $packageName -or
    !(Test-Path -LiteralPath (Join-Path $PSScriptRoot 'Classes') -PathType Container)) {
    throw "Run this script from the game's $packageName source folder."
}
$tag = [Guid]::NewGuid().ToString('N')
$backup = "$package.$tag"
$cache = Join-Path $system "$packageName.ucl"
$cacheBackup = "$cache.$tag"
$ini = Join-Path $system "$packageName-Build-$tag.ini"

# Use only the engine packages needed by the stock parent classes.
$enginePackages = 'Core','Engine','Fire','Editor','UnrealEd','IpDrv','UWeb','GamePlay','UnrealGame','XGame_rc','XEffects','XWeapons_rc','XPickups_rc','XPickups','XGame','XWeapons','XInterface','UTClassic','Onslaught',$packageName
$settings = Get-Content -LiteralPath (Join-Path $system 'UT2004.ini')
$settings = $settings | Where-Object { $_ -notmatch '^\s*EditPackages\s*=' }
$settings = foreach ($line in $settings) {
    $line
    if ($line -match '^\[Editor\.EditorEngine\]\s*$') {
        foreach ($name in $enginePackages) { "EditPackages=$name" }
    }
}
Set-Content -LiteralPath $ini -Value $settings -Encoding Default

$assetsStaged = $false
Push-Location $system
try {
    & python $assetTool stage $gameRoot $packageName
    if ($LASTEXITCODE -ne 0) { throw 'XELUS asset staging failed.' }
    $assetsStaged = $true
    if (Test-Path -LiteralPath $package) {
        Move-Item -LiteralPath $package -Destination $backup
    }
    if (Test-Path -LiteralPath $cache) {
        Move-Item -LiteralPath $cache -Destination $cacheBackup
    }
    & $ucc make "ini=$([IO.Path]::GetFileName($ini))"
    if ($LASTEXITCODE -ne 0 -or !(Test-Path -LiteralPath $package)) {
        throw "$packageName compilation failed."
    }
    & python $assetTool verify $gameRoot $packageName
    if ($LASTEXITCODE -ne 0) { throw 'Embedded asset verification failed.' }
    if (Test-Path -LiteralPath $backup) { Remove-Item -LiteralPath $backup }
    if (Test-Path -LiteralPath $cacheBackup) { Remove-Item -LiteralPath $cacheBackup }
} catch {
    if (Test-Path -LiteralPath $backup) {
        Move-Item -LiteralPath $backup -Destination $package -Force
    }
    if (Test-Path -LiteralPath $cacheBackup) {
        Move-Item -LiteralPath $cacheBackup -Destination $cache -Force
    }
    throw
} finally {
    if ($assetsStaged) { & python $assetTool clean $gameRoot $packageName }
    Pop-Location
    Remove-Item -LiteralPath $ini -ErrorAction SilentlyContinue
}
