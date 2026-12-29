param(
    [Parameter(Mandatory = $true)]
    [string]$CartridgePath,
    [Parameter(Mandatory = $true)]
    [string]$OutputPath,
    [string]$ReportPath = "artwork-report.json",
    [ValidateSet("itunes", "musicbrainz")]
    [string[]]$ProviderOrder = @("itunes", "musicbrainz"),
    [switch]$Overwrite
)

function Normalize-Text([string]$Text) {
    if (-not $Text) {
        return ""
    }
    return (($Text.ToLowerInvariant() -replace "[^\p{L}\p{N}]+", " ").Trim() -replace "\s+", " ")
}

function Get-ItunesArtwork([string]$Artist, [string]$Album) {
    $term = [uri]::EscapeDataString("$Artist $Album")
    $url = "https://itunes.apple.com/search?term=$term&entity=album&limit=25"
    $data = Invoke-RestMethod -Uri $url -Method Get
    $normalizedAlbum = Normalize-Text $Album
    $normalizedArtist = Normalize-Text $Artist
    $match = @($data.results | Where-Object {
        (Normalize-Text $_.collectionName) -eq $normalizedAlbum -and
        (Normalize-Text $_.artistName) -eq $normalizedArtist
    }) | Select-Object -First 1
    if (-not $match) {
        return $null
    }
    $artwork = $match.artworkUrl100
    if (-not $artwork) {
        return $null
    }
    return [PSCustomObject]@{
        url = $artwork -replace "100x100(?:bb)?", "600x600"
        source = "itunes"
        candidate = "$($match.artistName) - $($match.collectionName)"
    }
}

function Get-MusicBrainzReleaseGroup([string]$Artist, [string]$Album) {
    $query = 'releasegroup:"{0}" AND artist:"{1}"' -f $Album.Replace('"', '\"'), $Artist.Replace('"', '\"')
    $url = "https://musicbrainz.org/ws/2/release-group/?query=$([uri]::EscapeDataString($query))&fmt=json&limit=25"
    $headers = @{ "User-Agent" = "Infinite-iPod-Artwork/1.0 (https://github.com/autonom-no-y/ipod)" }
    $data = $null
    for ($attempt = 1; $attempt -le 3; $attempt += 1) {
        try {
            $data = Invoke-RestMethod -Uri $url -Method Get -Headers $headers
            break
        } catch {
            if ($attempt -eq 3) {
                throw
            }
            Start-Sleep -Seconds ($attempt * 2)
        }
    }
    $normalizedAlbum = Normalize-Text $Album
    $normalizedArtist = Normalize-Text $Artist
    $match = @($data.release_groups | Where-Object {
        (Normalize-Text $_.title) -eq $normalizedAlbum -and
        @($_."artist-credit" | ForEach-Object { Normalize-Text $_.name }) -contains $normalizedArtist
    }) | Select-Object -First 1
    if (-not $match) {
        return $null
    }
    return [PSCustomObject]@{
        mbid = $match.id
        source = "musicbrainz"
        candidate = "$($match.title) - $($match.id)"
    }
}

function Test-CoverArt([string]$Mbid) {
    $url = "https://coverartarchive.org/release-group/$Mbid/front-500"
    try {
        $response = Invoke-WebRequest -Uri $url -Method Head -MaximumRedirection 5
        return $response.StatusCode -ge 200 -and $response.StatusCode -lt 400
    } catch {
        return $false
    }
}

$cartridge = Get-Content -Raw -LiteralPath $CartridgePath | ConvertFrom-Json
$report = @()

foreach ($album in @($cartridge.albums)) {
    $artist = if ($album.artist) { $album.artist } else { $cartridge.artist }
    $result = [PSCustomObject]@{
        album = $album.album_title
        artist = $artist
        status = "unmatched"
        provider = $null
        candidate = $null
        artwork_url = $null
        error = $null
    }

    if ($album.artwork_url -and -not $Overwrite) {
        $result.status = "existing"
        $result.artwork_url = $album.artwork_url
        $report += $result
        continue
    }

    foreach ($provider in $ProviderOrder) {
        try {
            if ($provider -eq "itunes") {
                $match = Get-ItunesArtwork -Artist $artist -Album $album.album_title
                if ($match) {
                    $album | Add-Member -NotePropertyName artwork_url -NotePropertyValue $match.url -Force
                    $result.status = "matched"
                    $result.provider = $match.source
                    $result.candidate = $match.candidate
                    $result.artwork_url = $match.url
                    break
                }
            } elseif ($provider -eq "musicbrainz") {
                $match = Get-MusicBrainzReleaseGroup -Artist $artist -Album $album.album_title
                if ($match -and (Test-CoverArt -Mbid $match.mbid)) {
                    $url = "https://coverartarchive.org/release-group/$($match.mbid)/front-500"
                    $album | Add-Member -NotePropertyName artwork_url -NotePropertyValue $url -Force
                    $album | Add-Member -NotePropertyName artwork_source -NotePropertyValue "cover-art-archive" -Force
                    $album | Add-Member -NotePropertyName artwork_mbid -NotePropertyValue $match.mbid -Force
                    $result.status = "matched"
                    $result.provider = "cover-art-archive"
                    $result.candidate = $match.candidate
                    $result.artwork_url = $url
                    break
                }
                Start-Sleep -Seconds 1
            }
        } catch {
            $result.error = $_.Exception.Message
        }
    }
    $report += $result
}

$cartridge | ConvertTo-Json -Depth 8 | Set-Content -LiteralPath $OutputPath -Encoding UTF8
[PSCustomObject]@{
    cartridge = $CartridgePath
    output = $OutputPath
    providers = @($ProviderOrder)
    albums = @($report)
} | ConvertTo-Json -Depth 8 | Set-Content -LiteralPath $ReportPath -Encoding UTF8
