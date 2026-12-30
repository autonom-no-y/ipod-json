$csvPath       = "$PSScriptRoot\..\albums.csv"
$cartridgesDir = "$PSScriptRoot\..\cartridges"

$lookup = @{}
foreach ($row in (Import-Csv $csvPath)) {
    if ($row.album_id -and $row.artwork_url) {
        $lookup[$row.album_id] = $row.artwork_url
    }
}
Write-Host "Loaded $($lookup.Count) artwork URLs"

$files   = Get-ChildItem "$cartridgesDir\*.json"
$patched = 0
$skipped = 0

foreach ($file in $files) {
    $cartridge = Get-Content $file.FullName -Raw -Encoding UTF8 | ConvertFrom-Json
    $changed   = $false

    foreach ($album in $cartridge.albums) {
        if ($album.album_id -and $lookup.ContainsKey($album.album_id)) {
            $url = $lookup[$album.album_id]
            if ($album.PSObject.Properties['artwork_url']) {
                if ($album.artwork_url -ne $url) {
                    $album.artwork_url = $url
                    $changed = $true
                }
            } else {
                $album | Add-Member -NotePropertyName artwork_url -NotePropertyValue $url
                $changed = $true
            }
        }
    }

    if ($changed) {
        $cartridge | ConvertTo-Json -Depth 6 | Set-Content $file.FullName -Encoding UTF8
        $patched++
    } else {
        $skipped++
    }
}

Write-Host "Done. Patched: $patched | Already current: $skipped"
