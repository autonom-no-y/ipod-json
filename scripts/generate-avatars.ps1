param(
    [string]$CartridgesPath = "$PSScriptRoot\..\cartridges",
    [string]$OutputPath     = "$PSScriptRoot\..\artist-avatars.json"
)

$avatars = @{}

foreach ($file in Get-ChildItem $CartridgesPath -Filter '*.json') {
    $j = Get-Content $file.FullName -Raw | ConvertFrom-Json
    $first = $j.albums | Where-Object { $_.artwork_url } | Select-Object -First 1
    if ($first) {
        $avatars[$file.BaseName] = $first.artwork_url
    }
}

$avatars | ConvertTo-Json | Set-Content $OutputPath -Encoding UTF8
Write-Host "Generated avatars for $($avatars.Count) artists"
