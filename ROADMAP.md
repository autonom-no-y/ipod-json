# ipod-json Roadmap

## What This Repo Does

Cartridge JSON builder and data store for the iPod project:

1. **Cartridges** — generates per-artist discography JSONs from YouTube Music via yt-dlp, served from `cartridges/`
2. **Artist data** — stores `artists.csv` and `topic-artists.csv`, converts them to `artists.json` and `topic-artists.json` served via GitHub Pages
3. **Album data** — maintains `albums.csv` (all albums across all cartridges), used by `ipod-covers` to fetch and upload artwork
4. **Catalog** — maintains `catalog.json` as the master index of all cartridges

---

## The 4-Repo Pipeline (Big Picture)

```
ipod-artist  →  ipod-covers  →  ipod-json  →  ipod-ui
                                (this repo)
```

- **ipod-artist** — discovers artists, enriches with MusicBrainz data, stores `artists.csv` + `topic-artists.csv` with source `cover_art_url` values (MusicBrainz CAA / Deezer)
- **ipod-covers** — downloads artist portraits from source URLs, uploads to R2, writes R2 URLs back to `artists.csv` + `topic-artists.csv` in ipod-artist, then dispatches `build-json` here
- **ipod-json** — pulls updated CSVs from ipod-artist, regenerates `artists.json` + `topic-artists.json`, patches album artwork into cartridges ← you are here
- **ipod-ui** — the iPod interface, reads from ipod-json GitHub Pages

---

## Dispatch Chain

```
ipod-artist workflow (1st + 15th monthly)
      │
      │  repository_dispatch → fetch-artist-covers
      ▼
ipod-covers: fetch_artist_covers.py
      │  downloads portraits, uploads to R2
      │  commits artists.csv + topic-artists.csv → ipod-artist
      │
      │  repository_dispatch → build-json
      ▼
ipod-json: build-json.yml
      │  pulls artists.csv + topic-artists.csv from ipod-artist
      │  runs build-json.py → regenerates artists.json + topic-artists.json
      │  commits + pushes → GitHub Pages updated
      ▼
ipod-ui reads updated artists.json with R2 cover_art_url values
```

Album art dispatch chain (separate, triggered by generate-cartridge.yml):

```
ipod-json: generate-cartridge.yml
      │  generates cartridge, exports albums.csv
      │
      │  repository_dispatch → fetch-covers
      ▼
ipod-covers: fetch_covers.py
      │  fetches album art, uploads to R2, updates albums.csv
      │
      │  repository_dispatch → patch-artwork
      ▼
ipod-json: patch-artwork.yml
      │  pulls albums.csv from ipod-covers
      │  patches artwork_url into cartridges
      │  commits cartridges/ + albums.csv
```

---

## Current State

### Completed
- [x] Cartridge generation pipeline — `export-releases.ps1` + `generate-cartridge.yml`
- [x] Bulk generation — `bulk-export.ps1` + `bulk-generate.yml`
- [x] Album art patch pipeline — `patch-artwork.yml` + `patch-artwork.ps1`
- [x] `build-json.py` — converts `artists.csv` + `topic-artists.csv` to JSON
- [x] `albums.csv` fully populated with R2 artwork URLs for ~200 artists
- [x] `catalog.json` maintained as cartridge index
- [x] GitHub Pages serving `artists.json`, `topic-artists.json`, `catalog.json`

### To Build
- [ ] `build-json.yml` — workflow triggered by `repository_dispatch` type `build-json`
- [ ] Retire `generate-avatars.ps1` and `artist-avatars.json` — replaced by `cover_art_url` in `artists.json`
- [ ] Add `artists.json` + `topic-artists.json` regeneration step to `patch-artwork.yml`

---

## Changes Needed

### 1. New workflow: `build-json.yml`

**Problem**: `fetch_artist_covers.py` in ipod-covers dispatches `build-json` to this repo after writing R2 portrait URLs back to `artists.csv` + `topic-artists.csv` in ipod-artist. No workflow here listens for it — the dispatch fires into nothing.

**Fix**: Create `.github/workflows/build-json.yml` that:
1. Pulls `artists.csv` + `topic-artists.csv` from ipod-artist via GitHub API
2. Runs `build-json.py` to regenerate `artists.json` + `topic-artists.json`
3. Commits both JSONs + both CSVs and pushes so GitHub Pages updates

This is the only thing needed to close the artist portrait loop end-to-end.

---

### 2. Retire `generate-avatars.ps1` and `artist-avatars.json`

**Problem**: `generate-avatars.ps1` builds `artist-avatars.json` by grabbing the first album art URL from each cartridge as a proxy for artist portrait. This was a workaround — once `cover_art_url` in `artists.json` has real R2 portrait URLs, ipod-ui should use that field directly.

**Fix**:
- Delete `scripts/generate-avatars.ps1`
- Delete `artist-avatars.json`
- Remove the `generate-avatars.ps1` step from `patch-artwork.yml`
- Remove `artist-avatars.json` from the `git add` line in `patch-artwork.yml`
- ipod-ui reads `cover_art_url` from `artists.json` instead

Do this after `build-json.yml` is live and `artists.json` is confirmed to have R2 portrait URLs populated.

---

### 3. Add JSON regeneration to `patch-artwork.yml`

**Problem**: After `patch-artwork.yml` runs, `artists.json` and `topic-artists.json` are not regenerated. If `cover_art_url` in those files is stale (still pointing at MusicBrainz/Deezer source URLs instead of R2), ipod-ui won't see the correct portrait URLs after an artwork patch run.

**Fix**: Add a step to `patch-artwork.yml` after the artwork patch that:
1. Pulls `artists.csv` + `topic-artists.csv` from ipod-artist
2. Runs `build-json.py`
3. Includes `artists.json` + `topic-artists.json` in the commit

This is a secondary concern — the `build-json` dispatch from ipod-covers handles the primary portrait URL update path. But it ensures `patch-artwork.yml` runs never leave the JSONs stale.

---

## Secrets

| Secret | Purpose |
|---|---|
| `DISPATCH_TOKEN` | PAT with `repo` scope — pulls CSVs from ipod-artist, dispatches to ipod-covers |

---

## Files

| File | Purpose |
|---|---|
| `artists.csv` | Master artist list — pulled from ipod-artist, source of truth for `artists.json` |
| `topic-artists.csv` | Topic channel artists — same pattern |
| `artists.json` | GitHub Pages — consumed by ipod-ui and ipod-covers for artist data |
| `topic-artists.json` | GitHub Pages — same for topic artists |
| `albums.csv` | All albums across all cartridges — consumed by ipod-covers artwork pipeline |
| `catalog.json` | Master cartridge index — consumed by ipod-ui |
| `artist-avatars.json` | **To be deleted** — workaround replaced by `cover_art_url` in `artists.json` |
