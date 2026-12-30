param(
    [string]$CartridgesPath = "cartridges",
    [string]$CatalogPath = "catalog.json",
    [string]$CsvPath = "artists.csv"
)

function SlugToName($slug) {
    $name = $slug -replace '-discography$', ''
    ($name -split '-' | ForEach-Object {
        if ($_ -match '^\d+$') { $_ }
        else { $_.Substring(0,1).ToUpper() + $_.Substring(1) }
    }) -join ' '
}

# Build lookup: output_name -> artist
$lookup = @{}
if (Test-Path $CsvPath) {
    Import-Csv $CsvPath | ForEach-Object {
        if ($_.output_name -and $_.artist) {
            $lookup[$_.output_name] = $_.artist
        }
    }
}

$files = Get-ChildItem $CartridgesPath -Filter '*.json'
$patched = 0

foreach ($file in $files) {
    $json = Get-Content $file.FullName -Raw | ConvertFrom-Json



    $slug = $file.BaseName
    $artist = if ($lookup.ContainsKey($slug)) { $lookup[$slug] } else { SlugToName $slug }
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
