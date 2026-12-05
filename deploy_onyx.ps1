# ASGARD Deploy Script: Gno.land Onyx Testnet (Gnome Tavern Hackathon)
# Zero-trace: never stores mnemonics or passwords in files.
param(
    [string]$KeyName = "asgard_owner",
    [string]$ChainId = "onyx-1",
    [string]$Remote = "https://rpc.onyx.testnets.gno.land:443",
    [string]$Namespace = ""
)

$ErrorActionPreference = "Stop"
$gnoBin = "C:\Users\pan_jeskyne\go\bin\gno.exe"
$gnokeyBin = "C:\Users\pan_jeskyne\go\bin\gnokey.exe"
$realmDir = $PSScriptRoot

if (-not (Test-Path $gnoBin) -or -not (Test-Path $gnokeyBin)) {
    Write-Error "Chybi gno.exe nebo gnokey.exe v C:\Users\pan_jeskyne\go\bin"
    exit 1
}

Write-Host "=== [1/4] Kontrola lokalniho gnokey uctu ($KeyName) ===" -ForegroundColor Cyan
$keys = & $gnokeyBin list 2>&1 | Out-String
if ($keys -notmatch $KeyName) {
    Write-Host "Ucet '$KeyName' zatim neexistuje. Spoustim interaktivni gnokey add..." -ForegroundColor Yellow
    & $gnokeyBin add $KeyName
    if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }
    $keys = & $gnokeyBin list 2>&1 | Out-String
}

$addrMatch = [regex]::Match($keys, "(?m)^.*\b$KeyName\b.*?(g1[a-z0-9]{38})")
if (-not $addrMatch.Success) {
    Write-Error "Nepodarilo se nacist g1 adresu pro ucet $KeyName."
    exit 1
}
$ownerAddr = $addrMatch.Groups[1].Value
$ns = if ($Namespace -ne "") { $Namespace } else { $ownerAddr }
$pkgPath = "gno.land/r/$ns/sbnftwallet"

Write-Host "Adresa uctu: $ownerAddr" -ForegroundColor Green
Write-Host "Cilovy Realm: $pkgPath" -ForegroundColor Green

Write-Host "`n=== [2/4] Aktualizace gnomod.toml a beh gno test ===" -ForegroundColor Cyan
Set-Content -Path (Join-Path $realmDir "gnomod.toml") -Value "module = `"$pkgPath`"`ngno = `"0.9`"`n" -Encoding UTF8
Push-Location $realmDir
try {
    & $gnoBin test -v .
    if ($LASTEXITCODE -ne 0) {
        Write-Error "gno test selhal — nasazeni zablokovano!"
        exit 1
    }
} finally {
    Pop-Location
}

Write-Host "`n=== [3/4] Kontrola zustatku na Onyx testnetu ($ChainId) ===" -ForegroundColor Cyan
$balOut = & $gnokeyBin query "auth/accounts/$ownerAddr" -remote $Remote 2>&1 | Out-String
Write-Host $balOut
if ($balOut -notmatch "ugnot") {
    Write-Host "Ucet zatim nema testovaci GNOT!" -ForegroundColor Yellow
    Write-Host "1. Otevri https://faucet.gno.land/ a posli testovaci GNOT na: $ownerAddr" -ForegroundColor Yellow
    Write-Host "2. Pak spust tento skript znovu: .\deploy_onyx.ps1" -ForegroundColor Yellow
    exit 0
}

Write-Host "`n=== [4/4] Nasazeni Realmu na Gno.land Onyx testnet ===" -ForegroundColor Cyan
& $gnokeyBin maketx addpkg `
    -pkgpath $pkgPath `
    -pkgdir $realmDir `
    -gas-wanted 30000000 `
    -gas-fee 60000ugnot `
    -max-deposit 10000000ugnot `
    -chainid $ChainId `
    -remote $Remote `
    -broadcast `
    $KeyName

if ($LASTEXITCODE -eq 0) {
    Write-Host "`nHOTOVO! Zivy gnoweb odkaz:" -ForegroundColor Green
    Write-Host "https://onyx.testnets.gno.land/r/$ns/sbnftwallet" -ForegroundColor Green
}
