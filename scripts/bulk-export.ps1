param(
    [string]$CsvPath = "artists.csv"
)

$artists = Import-Csv $CsvPath
$total = $artists.Count
$i = 0

foreach ($row in $artists) {
    $i++
    $url = $row.youtube_url
    $type = $row.youtube_type
    $out = "cartridges/$($row.output_name).json"

    Write-Host "[$i/$total] $($row.handle) ($type)"

    if (-not $url) {
        Write-Warning "  Skipping - no youtube_url"
        continue
    }

    if (Test-Path $out) {
        Write-Host "  Skipping - $out already exists"
        continue
    }

    try {
        ./scripts/export-releases.ps1 -ReleasesUrl $url -OutputPath $out -YoutubeType $type
        ./scripts/update-catalog.ps1 -CartridgePath $out -OutputName $row.output_name
        Write-Host "  Done"
    } catch {
        Write-Warning "  Failed: $_"
    }
}

Write-Host "`nFinished $i artists."
