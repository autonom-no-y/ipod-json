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
