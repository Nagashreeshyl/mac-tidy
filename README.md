# mac-tidy

One zsh script that shows what is eating your Mac's disk and RAM, and cleans only things that rebuild themselves. No install, no dependencies, no background daemon.

## Usage

```bash
curl -fsSLO https://raw.githubusercontent.com/Nagashreeshyl/mac-tidy/main/mac-tidy.sh
chmod +x mac-tidy.sh
./mac-tidy.sh            # report only, deletes nothing
./mac-tidy.sh --clean    # asks y/N before every cleanup step
```

Read the script before you run `--clean`. It is short.

Options (environment variables):

| Variable | Default | Meaning |
|---|---|---|
| `PROJECTS` | `~/projects` | Where your code lives |
| `STALE_DAYS` | `30` | A project counts as idle when no file in it changed for this many days |

```bash
PROJECTS=~/code STALE_DAYS=60 ./mac-tidy.sh
```

## What it reports

- Disk use, RAM, swap, memory pressure, top memory and CPU apps
- **Browser code-sign clones** in `/private/var/folders/.../X/`. Chrome, Edge and Brave copy themselves there on updates and often leave old copies behind. These show up as "System Data" in Storage settings. `du` overcounts them because they are APFS clones, so the real space saved is often smaller than shown.
- Temp and cache folders: `~/Library/Caches`, `~/.cache`, npm, uv, Xcode DerivedData
- Biggest folders in `~/Library/Application Support` (report only, never deleted)
- `node_modules`, `.next`, `venv`, `.venv` and `Pods` in projects you have not edited for `STALE_DAYS` days
- The Bin
- Plain-text password exports (`*password*.csv`) in Documents, Downloads or Desktop

## What `--clean` can delete

Only after you answer `y`:

| Item | How it comes back |
|---|---|
| Browser clones (skipped while that browser is running) | The browser recreates one when needed |
| Caches and DerivedData | Apps rebuild them |
| `node_modules` / `.next` | `npm install` / `npm run build` |
| `venv` / `.venv` | `pip install -r requirements.txt` or `uv sync` |
| `Pods` | `pod install` |
| Bin | It doesn't. Emptying the Bin is permanent |

It never touches your source code, `.git`, `.env` files or app data.

**Caveat:** a Python venv may contain packages you installed by hand and never added to `requirements.txt`. If you're not sure, answer `N`.

## Requirements

macOS with zsh, the default shell since Catalina.

## License

MIT
