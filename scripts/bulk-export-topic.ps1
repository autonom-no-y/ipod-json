$csv = Import-Csv "$PSScriptRoot\..\topic-artists.csv"
$cartridgesDir = "$PSScriptRoot\..\cartridges"

$grouped = $csv | Group-Object -Property output_name

foreach ($group in $grouped) {
    $outputName = $group.Name
    $artist     = $group.Group[0].artist
    $outPath    = "$cartridgesDir\$outputName.json"

    if (Test-Path $outPath) {
        Write-Host "SKIP $outputName (already exists)"
        continue
    }

    Write-Host "Processing $artist ($outputName) - $($group.Group.Count) album(s)"

    $albums = @()

    foreach ($row in $group.Group) {
        $url = $row.playlist_url.Trim()
        Write-Host "  Fetching $url"

        try {
            $raw = yt-dlp --flat-playlist -J $url 2>$null | ConvertFrom-Json
        } catch {
            Write-Warning "  Failed to fetch $url - skipping"
            continue
        }

        if (-not $raw -or -not $raw.entries -or $raw.entries.Count -eq 0) {
            Write-Warning "  No tracks found at $url - skipping"
            continue
        }

        $trackNumber = 0
        $tracks = @(
            foreach ($entry in $raw.entries) {
                if (-not $entry.title) { continue }
                $trackNumber++
                [PSCustomObject]@{
                    track_number = $trackNumber
                    title        = $entry.title
                    youtube_id   = $entry.id
                    url          = $entry.url
                    duration_sec = $entry.duration
                }
            }
        )

        $albums += [PSCustomObject]@{
            album_title  = $raw.title
            album_id     = $raw.id
            artist       = $artist
            artwork_url  = ""
            tracks       = $tracks
        }
    }

    if ($albums.Count -eq 0) {
        Write-Warning "No albums collected for $outputName - skipping"
        continue
    }

    [PSCustomObject]@{
        cartridge_title = "$artist discography"
        artist          = $artist
        albums          = $albums
    } | ConvertTo-Json -Depth 6 | Set-Content -Path $outPath -Encoding UTF8

    powershell "$PSScriptRoot\update-catalog.ps1" -CartridgePath $outPath -OutputName $outputName
    Write-Host "Done: $outputName ($($albums.Count) albums)"
}
