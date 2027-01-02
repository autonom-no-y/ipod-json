# ipod-json Roadmap

## What This Repo Does

Cartridge JSON builder and data store for the iPod project:

1. **Cartridges** — generates per-artist discography JSONs from YouTube via yt-dlp, served from `cartridges/`
2. **Artist data** — stores `artists.csv`, converts to `artists.json` served via GitHub Pages
3. **Album data** — maintains `albums.csv` (all albums across all cartridges), used by `ipod-covers` to fetch and upload artwork
4. **Catalog** — maintains `catalog.json` as the master index of all cartridges

---

## The 4-Repo Pipeline

```
ipod-artist  →  ipod-covers  →  ipod-json  →  ipod-ui
                                (this repo)
```

---

## Dispatch Chains

### Artist portrait chain
```
ipod-artist: update-artists workflow
  → repository_dispatch → fetch-artist-covers
  → ipod-covers: fetch_artist_covers.py
      uploads portraits to R2, commits artists.csv → ipod-artist
  → repository_dispatch → build-json
  → ipod-json: build-json.yml
      pulls artists.csv, runs build-json.py
      commits artists.json → GitHub Pages updated
```

### Album art chain
```
ipod-json: generate-cartridge.yml
  → repository_dispatch → fetch-covers
  → ipod-covers: fetch_covers.py
      fetches album art, uploads to R2, updates albums.csv
  → repository_dispatch → patch-artwork
  → ipod-json: patch-artwork.yml
      patches artwork_url into cartridges
      pulls artists.csv, regenerates artists.json
      commits cartridges/ + albums.csv + artists.json
```

---

## Workflows

| Workflow | Trigger | Does |
|---|---|---|
| `build-json.yml` | `repository_dispatch: build-json` | Pulls `artists.csv`, runs `build-json.py`, commits `artists.json` |
| `patch-artwork.yml` | `repository_dispatch: patch-artwork` | Patches artwork into cartridges, regenerates `artists.json` |
| `generate-cartridge.yml` | Manual / scheduled | Generates cartridge JSON for one artist |
| `bulk-generate.yml` | Manual | Bulk cartridge generation |

---

## Files

| File | Purpose |
|---|---|
| `artists.csv` | Pulled from ipod-artist on each build-json run |
| `artists.json` | GitHub Pages — consumed by ipod-ui and ipod-covers |
| `albums.csv` | All albums — consumed by ipod-covers artwork pipeline |
| `catalog.json` | Master cartridge index — consumed by ipod-ui |
| `cartridges/` | Per-artist discography JSONs |

---

## Secrets

| Secret | Purpose |
|---|---|
| `DISPATCH_TOKEN` | PAT with `repo` scope — pulls CSVs from ipod-artist, dispatches to ipod-covers |

---

## Current Status

### Completed
- [x] Cartridge generation pipeline
- [x] Bulk generation
- [x] Album art patch pipeline
- [x] `build-json.py` — converts `artists.csv` to `artists.json`
- [x] `build-json.yml` — listens for `build-json` dispatch
- [x] `patch-artwork.yml` — patches artwork + regenerates `artists.json`
- [x] `topic-artists.csv` + `topic-artists.json` retired — all artists in single `artists.csv`
- [x] `albums.csv` populated with R2 artwork URLs for existing artists
- [x] GitHub Pages serving `artists.json`, `catalog.json`

### To Do
- [ ] Trigger full pipeline run end-to-end to verify dispatch chain
- [ ] Verify `artists.json` on GitHub Pages includes `youtube_url` + `youtube_type` columns
