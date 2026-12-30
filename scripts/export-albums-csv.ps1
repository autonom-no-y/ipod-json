param(
    [string]$CartridgesPath = "cartridges",
    [string]$OutputPath = "albums.csv"
)

$rows = foreach ($file in Get-ChildItem $CartridgesPath -Filter '*.json') {
    $j = Get-Content $file.FullName -Raw | ConvertFrom-Json
    foreach ($album in $j.albums) {
        [PSCustomObject]@{
            output_name = $file.BaseName
            artist      = $j.artist
            album_title = $album.album_title
            album_id    = $album.album_id
            artwork_url = $album.artwork_url
        }
    }
}

$rows | Export-Csv $OutputPath -NoTypeInformation -Encoding UTF8
Write-Host "Exported $($rows.Count) albums to $OutputPath"
