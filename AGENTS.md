# dotfiles_new — mise dot source directory

## Critical constraint

- home-manager also writes dotfiles. Never put a file home-manager owns under `home/`, and never run `mise dot apply --force` without checking that no conflict is a home-manager symlink.
- Do not run `mise dot apply` on proxmox-* hosts.
- Live configs are symlinks into this checkout, so switching branches here changes them at once. Keep this checkout on main and use `git worktree` for other branches.
- Workflow details: `skills/mise-dot/SKILL.md`.

## Repo structure

```
home/common/  → ~  (all machines)
home/macos/   → ~  (macOS: borders, bottom, ghostty/config, karabiner, mise, paneru, sketchybar)
home/linux/   → ~  (Linux: niri, rofi, easyeffects)
```

- Paths under `home/<group>/` are the target paths as-is, with no prefixes.
- Executable bits are tracked in git.
- Groups are declared in `mise.toml`. `mise.macos.toml` and `mise.linux.toml` select them per OS through `auto_env` in `.miserc.toml`.
- `karabiner.json` and `.gemini/GEMINI.md` are copied with 0600, not symlinked. After editing the live file, run `mise dot add <target>` to copy the edit back.

## External deps

- `[bootstrap.repos]` in `mise.toml` clones `ghostty-shaders` into `~/.config/ghostty/ghostty-shaders` (`mise bootstrap repos apply`).
