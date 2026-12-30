param(
    [string]$CartridgesPath = "cartridges",
    [string]$CatalogPath = "catalog.json"
)

function SlugToName($slug) {
    # Remove trailing -discography, title-case each word
    $name = $slug -replace '-discography$', ''
    ($name -split '-' | ForEach-Object {
        if ($_ -match '^\d+$') { $_ }  # keep numbers as-is
        else { $_.Substring(0,1).ToUpper() + $_.Substring(1) }
    }) -join ' '
}

$files = Get-ChildItem $CartridgesPath -Filter '*.json'
$patched = 0

foreach ($file in $files) {
    $json = Get-Content $file.FullName -Raw | ConvertFrom-Json

    if ($json.artist -ne $null -and $json.cartridge_title -notmatch '^ discography') { continue }

    $slug = $file.BaseName
    $artist = SlugToName $slug
    $json.artist = $artist
    $json.cartridge_title = "$artist discography"

    foreach ($album in $json.albums) {
        if ($album.artist -eq $null) { $album.artist = $artist }
    }

    $json | ConvertTo-Json -Depth 6 | Set-Content $file.FullName -Encoding UTF8
    Write-Host "Patched: $($file.Name) -> $artist"
    $patched++
}

Write-Host "`nPatched $patched files. Rebuilding catalog..."

# Rebuild catalog from all cartridges
$entries = foreach ($file in (Get-ChildItem $CartridgesPath -Filter '*.json')) {
    $j = Get-Content $file.FullName -Raw | ConvertFrom-Json
    [PSCustomObject]@{
        title  = $j.cartridge_title
        artist = $j.artist
        file   = "cartridges/$($file.Name)"
    }
}

$catalog = [PSCustomObject]@{
    cartridges = [object[]]($entries | Sort-Object -Property title)
}
$catalog | ConvertTo-Json -Depth 4 | Set-Content $CatalogPath -Encoding UTF8
Write-Host "catalog.json rebuilt with $($entries.Count) entries."
