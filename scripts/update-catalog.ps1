param(
    [Parameter(Mandatory = $true)]
    [string]$CartridgePath,
    [Parameter(Mandatory = $true)]
    [string]$OutputName,
    [string]$CatalogPath = "catalog.json"
)

$cartridge = Get-Content -Raw -Path $CartridgePath | ConvertFrom-Json
$file = "cartridges/$OutputName.json"

if (Test-Path -LiteralPath $CatalogPath) {
    $catalog = Get-Content -Raw -Path $CatalogPath | ConvertFrom-Json
} else {
    $catalog = [PSCustomObject]@{ cartridges = @() }
}

$entry = [PSCustomObject]@{
    title = if ($cartridge.cartridge_title) { $cartridge.cartridge_title } else { $cartridge.artist }
    artist = $cartridge.artist
    file = $file
}

$entries = @(
    @($catalog.cartridges | Where-Object { $_.file -ne $file })
    $entry
)
$catalog.cartridges = [object[]]($entries | Sort-Object -Property title)

$catalog | ConvertTo-Json -Depth 6 | Set-Content -Path $CatalogPath -Encoding UTF8
