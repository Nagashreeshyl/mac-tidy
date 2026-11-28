#!/bin/zsh
# mac-tidy: find what's eating disk/RAM, and clean only things that rebuild themselves.
#   ./mac-tidy.sh          report only (deletes nothing)
#   ./mac-tidy.sh --clean  asks y/n before each cleanup
# Project dependency folders are only offered if the project wasn't edited for $STALE_DAYS days.
# Settings: STALE_DAYS=60 PROJECTS=~/code ./mac-tidy.sh
STALE_DAYS=${STALE_DAYS:-30}
PROJECTS=${PROJECTS:-$HOME/projects}
CLEAN=0; [[ $1 == --clean ]] && CLEAN=1
TMPROOT=$(dirname "$(getconf DARWIN_USER_TEMP_DIR)")   # /private/var/folders/xx/yyy

h() { print -P "\n%B== $1 ==%b"; }
size() { du -sh "$@" 2>/dev/null | sort -rh; }
ask() { (( CLEAN )) || return 1; read -q "?$1 [y/N] " && { echo; return 0; }; echo; return 1; }
running() { pgrep -xq "$1"; }

h "Disk"
df -h /System/Volumes/Data | tail -1 | awk '{print "Used " $3 " of " $2 ", free " $4 " (" $5 ")"}'

h "Memory"
sysctl -n hw.memsize | awk '{printf "RAM: %d GB\n", $1/1073741824}'
sysctl -n vm.swapusage
memory_pressure | tail -1
echo "Top memory users:"
ps -Ao rss=,pcpu=,comm= -m | head -8 | awk '{n=$3; for(i=4;i<=NF;i++) n=n" "$i; sub(/.*\//,"",n); printf "  %6.0f MB  %5s%% CPU  %s\n",$1/1024,$2,n}'
echo "Top CPU users:"
ps -Ao pcpu=,comm= -r | head -5 | awk '{n=$2; for(i=3;i<=NF;i++) n=n" "$i; sub(/.*\//,"",n); printf "  %5s%%  %s\n",$1,n}'

h "Browser code-sign clones (hidden 'System Data')"
# Chromium browsers copy themselves here on each update and often never clean up.
echo "(sizes overcount: these are APFS clones sharing space with the app, real savings are usually smaller)"
for d in "$TMPROOT"/X/*.code_sign_clone(N); do
  app=${${d:t}%.code_sign_clone}
  print "$(du -sh "$d" | cut -f1)  $app  ($(ls "$d" | wc -l | tr -d ' ') copies)"
  case $app in
    com.google.Chrome) proc="Google Chrome" ;;
    com.microsoft.edgemac) proc="Microsoft Edge" ;;
    com.brave.Browser) proc="Brave Browser" ;;
    *) proc="" ;;
  esac
  if [[ -n $proc ]] && running "$proc"; then echo "   ($proc is running, quit it first to clean)"; continue; fi
  [[ -z $proc ]] && { echo "   (unknown app, skipped: delete by hand if it's not running)"; continue; }
  ask "   Delete stale $app clones?" && rm -rf "$d"/* && echo "   cleaned"
done

h "Temp / cache folders"
size "$TMPROOT"/T "$TMPROOT"/C ~/Library/Caches ~/.cache ~/.npm ~/.local/share/uv ~/Library/Developer/Xcode/DerivedData
ask "Clear ~/Library/Caches, ~/.cache, npm & uv caches, Xcode DerivedData?" && {
  rm -rf ~/Library/Caches/* ~/.cache/* ~/Library/Developer/Xcode/DerivedData/* 2>/dev/null
  command -v npm >/dev/null && npm cache clean --force >/dev/null 2>&1
  command -v uv  >/dev/null && uv cache clean >/dev/null 2>&1
  echo "cleaned"
}

h "Biggest app data (~/Library/Application Support)"
size ~/Library/Application\ Support/* | head -8

h "Dependency folders in projects not edited for $STALE_DAYS+ days ($PROJECTS)"
# Only folders that a package manager can fully recreate. A project counts as active
# if any file outside these folders changed in the last $STALE_DAYS days.
DEPS=(-name node_modules -o -name .next -o -name .venv -o -name venv -o -name Pods)
stale=()
for d in "${(@f)$(find "$PROJECTS" -type d \( $DEPS \) -prune -not -path '*/extensions/*' 2>/dev/null)}"; do
  [[ -z $d ]] && continue
  recent=$(find "${d:h}" -type d \( $DEPS -o -name .git \) -prune -o -type f ! -name .DS_Store -mtime -$STALE_DAYS -print -quit 2>/dev/null)
  [[ -z $recent ]] && stale+=("$d")
done
if (( ${#stale} )); then
  size "${stale[@]}"
  ask "Delete these ${#stale} folders? (rebuild with npm install / pip install / build)" && rm -rf "${stale[@]}" && echo "cleaned"
else echo "none"; fi

h "Bin"
size ~/.Trash
ask "Empty the Bin? (permanent)" && rm -rf ~/.Trash/* && echo "emptied"

h "Security check"
found=(~/Documents/*[Pp]assword*.csv(N) ~/Downloads/*[Pp]assword*.csv(N) ~/Desktop/*[Pp]assword*.csv(N))
(( ${#found} )) && { echo "Plain-text password exports found (anyone with file access can read them):"; printf '  %s\n' "${found[@]}"; } || echo "ok"

(( CLEAN )) || echo "\nReport only. Run with --clean to clean (asks before each step)."
