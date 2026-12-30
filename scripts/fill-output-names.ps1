$lines = [System.IO.File]::ReadAllLines('C:\Users\uthin\Desktop\ipod-json\missed-artists.csv')
$out = New-Object System.Collections.Generic.List[string]
$out.Add($lines[0])
for ($i = 1; $i -lt $lines.Count; $i++) {
    $r = $lines[$i]
    if ($r -eq '') { continue }
    $c = $r -split ','
    $h = $c[0]
    $o = $c[1]
    $m = if ($c.Count -gt 2) { $c[2] } else { '' }
    if ($m -eq 'TRUE' -and $o -eq '') {
        $o = ($h.ToLower() -replace '[^a-z0-9]+', '-' -replace '^-|-$', '') + '-discography'
    }
    $out.Add($h + ',' + $o + ',' + $m)
}
[System.IO.File]::WriteAllLines(
    'C:\Users\uthin\Desktop\ipod-json\missed-artists.csv',
    [string[]]$out,
    [System.Text.Encoding]::ASCII
)
Write-Host "Done. Wrote $($out.Count) rows."
