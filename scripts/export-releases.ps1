param(
    [Parameter(Mandatory = $true)]
    [string]$ReleasesUrl,
    [string]$OutputPath = "artist_discography.json"
)

$channelRaw = yt-dlp --flat-playlist -J $ReleasesUrl | ConvertFrom-Json
$channelArtist = if ($channelRaw.uploader) { $channelRaw.uploader } elseif ($channelRaw.channel) { $channelRaw.channel } else { $channelRaw.title }
$albumUrls = @($channelRaw.entries | ForEach-Object { $_.url })

if ($albumUrls.Count -eq 0) {
    throw "No album playlists were found at $ReleasesUrl."
}

$discography = foreach ($albumUrl in $albumUrls) {
    $albumRaw = yt-dlp --flat-playlist -J $albumUrl | ConvertFrom-Json
    [PSCustomObject]@{
        album_title = $albumRaw.title
        album_id = $albumRaw.id
        artist = $channelArtist
        tracks = @($albumRaw.entries | ForEach-Object {
            [PSCustomObject]@{
                track_number = $_.playlist_index
                title = $_.title
                youtube_id = $_.id
                url = $_.url
                duration_sec = $_.duration
            }
        })
    }
}

[PSCustomObject]@{
    cartridge_title = "$channelArtist discography"
    artist = $channelArtist
    albums = @($discography)
} | ConvertTo-Json -Depth 6 | Set-Content -Path $OutputPath -Encoding UTF8
