# iPod JSON cartridges

Generated cartridge JSON for the Infinite iPod PWA.

## Generate a cartridge

1. Open **Actions → Generate cartridge JSON**.
2. Run the workflow.
3. Enter a YouTube channel or Releases URL.
4. Enter an output filename without `.json`, such as `artist-discography`.

The workflow:

- Installs `yt-dlp`
- Runs `scripts/export-releases.ps1`
- Writes `cartridges/<output_name>.json`
- Updates `catalog.json`
- Commits and pushes the generated files

The raw catalog URL is:

```text
https://raw.githubusercontent.com/autonom-no-y/ipod-json/main/catalog.json
```

Cartridge files use:

```text
https://raw.githubusercontent.com/autonom-no-y/ipod-json/main/cartridges/<output_name>.json
```

## Generate a single playlist locally

The existing Actions workflow expects a channel Releases URL. For a single YouTube
playlist, run the local playlist generator instead:

```powershell
yt-dlp --version
pwsh ./scripts/export-playlist.ps1 `
  -PlaylistUrl "https://www.youtube.com/playlist?list=PLAYLIST_ID" `
  -OutputPath "cartridges/playlist-name.json"
pwsh ./scripts/update-catalog.ps1 `
  -CartridgePath "cartridges/playlist-name.json" `
  -OutputName "playlist-name"
```

The local generator requires `yt-dlp` on PATH. Commit and push the generated
cartridge and catalog when you are ready.

## Enrich album artwork locally

The artwork enrichment script preserves existing `artwork_url` values and tries
iTunes first, then MusicBrainz plus Cover Art Archive:

```powershell
pwsh ./scripts/enrich-artwork.ps1 `
  -CartridgePath "cartridges/1920s-swing.json" `
  -OutputPath "artwork-test/1920s-swing.json" `
  -ReportPath "artwork-test/1920s-swing-report.json"
```

Review the report before copying the enriched output over the repository
cartridge. The script does not commit or push anything.
