#!/bin/sh
# Check that $HOME after `mise dot apply` matches what chezmoi deployed before the migration.
# usage: scripts/verify-migration.sh [chezmoi-era-commit]
set -u
repo=$(cd "$(dirname "$0")/.." && pwd -P)
old=${1:-$(git -C "$repo" log -1 --format=%H -- .chezmoiignore.tmpl)^}
tmp=$(mktemp -d "${TMPDIR:-/tmp}/verify-migration.XXXXXX") || exit 2
trap 'rm -rf "$tmp"' EXIT

mode() { stat -L -c %a "$1" 2>/dev/null || stat -L -f %Lp "$1"; }
fail=0
bad() { echo "FAIL $*"; fail=1; }

mkdir -p "$tmp/src" "$tmp/home"
git -C "$repo" archive "$old" | tar -x -C "$tmp/src" || exit 2
chezmoi apply --source "$tmp/src" --destination "$tmp/home" --persistent-state "$tmp/state.db" --exclude=externals || exit 2

# copy-mode targets from mise.toml, e.g. "~/.gemini/GEMINI.md" = { mode = "copy", ... }
copies=$(sed -n 's|^"~/\([^"]*\)" = {.*mode = "copy".*|\1|p' "$repo/mise.toml")

n=0
for f in $(cd "$tmp/home" && find . -type f | sed 's|^\./||' | sort); do
  n=$((n + 1)); want="$tmp/home/$f"; got="$HOME/$f"
  [ -e "$got" ] || { bad "missing  ~/$f"; continue; }
  # the migration only ever appended a final newline
  cmp -s "$want" "$got" || { printf '\n' | cat "$want" - | cmp -s - "$got"; } || bad "content  ~/$f"
  [ "$(mode "$want")" = "$(mode "$got")" ] || bad "mode     ~/$f $(mode "$want") -> $(mode "$got")"
  if [ -L "$got" ]; then
    case $(readlink "$got") in "$repo"/home/*) ;; *) bad "link     ~/$f -> $(readlink "$got")" ;; esac
  else
    printf '%s\n' "$copies" | grep -qxF "$f" || bad "not link ~/$f"
  fi
done

for d in .config/karabiner .config/shelley; do
  [ -d "$tmp/home/$d" ] && { [ "$(mode "$HOME/$d")" = 700 ] || bad "dirmode  ~/$d $(mode "$HOME/$d")"; }
done
[ -d "$HOME/.config/ghostty/ghostty-shaders/.git" ] || bad "missing  ~/.config/ghostty/ghostty-shaders (mise bootstrap repos apply)"

[ "$n" -gt 0 ] || bad "chezmoi rendered no files from $old"
[ $fail = 0 ] && echo "PASS $n files match the chezmoi deployment of $(git -C "$repo" rev-parse --short "$old")"
exit $fail
