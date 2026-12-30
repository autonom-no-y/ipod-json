# ipod-json

Cartridge JSON for the Infinite iPod PWA. Each cartridge represents one artist's full discography, generated from YouTube Music.

---

## The Three Repos

### [ipod](https://github.com/autonom-no-y/ipod)
The front-end. A web-based iPod interface that reads cartridge JSON files to populate the music library and displays cover art using the `artwork_url` field in each album entry.

### [ipod-json](https://github.com/autonom-no-y/ipod-json) ← you are here
The cartridge builder. Scripts pull YouTube Music playlist data and generate the JSON cartridge files consumed by the iPod front-end. The `artwork_url` field in each album entry is patched in automatically from `ipod-covers` via GitHub Actions.

### [ipod-covers](https://github.com/autonom-no-y/ipod-covers)
The artwork pipeline. Maintains the master album list, fetches cover art from YouTube Music, uploads it to Cloudflare R2, and dispatches back to this repo to patch the URLs into cartridges.

---

## How It Works

```
YouTube Music channel (Releases tab)
        │
        │  yt-dlp (export-releases.ps1)
        ▼
cartridges/<output_name>.json   ← album + track data
        │
        │  export-albums-csv.ps1
        ▼
albums.csv   ← committed, dispatch fired to ipod-covers
        │
        │  ipod-covers: fetches art, uploads to R2, updates albums.csv
        │  dispatches back to ipod-json
        ▼
patch-artwork.ps1 runs automatically
        │
        ▼
cartridges/<output_name>.json   ← artwork_url patched in
```

---

## URLs

```text
https://raw.githubusercontent.com/autonom-no-y/ipod-json/main/catalog.json
https://raw.githubusercontent.com/autonom-no-y/ipod-json/main/cartridges/<output_name>.json
```

---

## Generate a cartridge via Actions

1. Open **Actions → Generate cartridge JSON**
2. Enter a YouTube channel Releases URL (e.g. `https://www.youtube.com/@metallica/releases`)
3. Enter an output name without `.json` (e.g. `metallica-discography`)

The workflow installs `yt-dlp`, runs `export-releases.ps1`, writes the cartridge, updates `catalog.json`, exports `albums.csv`, commits everything, then automatically triggers the artwork pipeline in `ipod-covers`. When covers are ready, `patch-artwork.yml` runs and patches `artwork_url` into the cartridge.

## Generate a single playlist locally

```powershell
powershell ./scripts/export-playlist.ps1 `
  -PlaylistUrl "https://www.youtube.com/playlist?list=PLAYLIST_ID" `
  -OutputPath "cartridges/playlist-name.json"
powershell ./scripts/update-catalog.ps1 `
  -CartridgePath "cartridges/playlist-name.json" `
  -OutputName "playlist-name"
```

Requires `yt-dlp` on PATH. Commit and push when ready.

## Bulk generate from artists.csv

```powershell
powershell ./scripts/bulk-export.ps1
```

Loops `artists.csv`, skips existing cartridges, and calls `export-releases.ps1` + `update-catalog.ps1` per artist.

## Generate from Topic channel playlists

For artists without an official YouTube channel (auto-generated Topic pages), add one row per album to `topic-artists.csv` and run:

```powershell
powershell ./scripts/bulk-export-topic.ps1
```

Loops `topic-artists.csv`, groups rows by `output_name`, merges all albums into one cartridge per artist.

---

## Scripts

| script | purpose |
|---|---|
| `export-releases.ps1` | generates a cartridge from a YouTube channel Releases URL |
| `export-playlist.ps1` | generates a cartridge from a single YouTube playlist URL |
| `update-catalog.ps1` | adds or updates a cartridge entry in `catalog.json` |
| `bulk-export.ps1` | batch runs `export-releases.ps1` over `artists.csv` |
| `bulk-export-topic.ps1` | batch runs over `topic-artists.csv` for Topic channel artists |
| `patch-artists.ps1` | retroactively fixes artist names across all cartridges |
| `export-albums-csv.ps1` | exports all albums to `albums.csv` for the covers pipeline |
| `patch-artwork.ps1` | patches `artwork_url` into cartridges from `albums.csv` |

---

## Workflows

| workflow | trigger | purpose |
|---|---|---|
| `generate-cartridge.yml` | manual | generates one cartridge, exports CSV, dispatches to `ipod-covers` |
| `bulk-generate.yml` | manual | bulk generates from `artists.csv` |
| `patch-artwork.yml` | `repository_dispatch` from `ipod-covers` | patches artwork URLs into cartridges |

---

## Secrets

| secret | purpose |
|---|---|
| `DISPATCH_TOKEN` | PAT with `contents` + `actions` write scope, used to dispatch to `ipod-covers` and pull `albums.csv` back |

---

## Dependencies

```
yt-dlp
```
