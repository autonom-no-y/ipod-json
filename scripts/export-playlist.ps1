param(
    [Parameter(Mandatory = $true)]
    [string]$PlaylistUrl,
    [string]$OutputPath = "playlist_cartridge.json"
)

$playlistRaw = yt-dlp --flat-playlist -J $PlaylistUrl | ConvertFrom-Json
if (-not $playlistRaw.entries -or $playlistRaw.entries.Count -eq 0) {
    throw "No tracks were found at $PlaylistUrl."
}

$artist = if ($playlistRaw.uploader) {
    $playlistRaw.uploader
} elseif ($playlistRaw.channel) {
    $playlistRaw.channel
} else {
    "Unknown artist"
}

$tracks = @(
    $trackNumber = 0
    foreach ($entry in $playlistRaw.entries) {
        if (-not $entry.title) {
            continue
        }
        $trackNumber += 1
        [PSCustomObject]@{
            track_number = $trackNumber
            title = $entry.title
            youtube_id = $entry.id
            url = $entry.url
            duration_sec = $entry.duration
        }
    }
)

$album = [PSCustomObject]@{
    album_title = $playlistRaw.title
    album_id = $playlistRaw.id
    artist = $artist
    tracks = $tracks
}

[PSCustomObject]@{
    cartridge_title = "$($playlistRaw.title) cartridge"
    artist = $artist
    albums = @($album)
} | ConvertTo-Json -Depth 6 | Set-Content -Path $OutputPath -Encoding UTF8
