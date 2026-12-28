---
name: mise-dot
description: How to deploy, add, edit and recover dotfiles in this repo with `mise dot` (mise's dotfiles feature, 2026.12+). Use when the user asks to apply dotfiles, add a new config file to the repo, sync edits made by an app back to the repo, fix a "refusing to overwrite existing files" error, or touches mise.toml's [dotfile_groups]. Replaces the old chezmoi workflow; never suggest chezmoi commands here.
---

# mise dot in dotfiles_new

`mise dot` is an alias of `mise dotfiles`. Run every command from the repo root:
the dotfiles config lives in the project `mise.toml`, not in the global config.
Check `mise dot <cmd> --help` before using a flag not listed here.

## Layout

- `home/<group>/<path>` deploys to `~/<path>`. No `dot_` / `executable_` / `private_` prefixes: the path is the target path.
- Groups: `common` (all machines), `macos`, `linux`. Declared in `mise.toml` with `target = "~"`, default mode `symlink-each` (one symlink per file, directories are real).
- Which groups a machine gets: `.miserc.toml` sets `auto_env = true`, so mise loads `mise.macos.toml` or `mise.linux.toml` by OS, and its `[bootstrap] dotfile_groups` picks the groups. `auto_env` only works in `.miserc.toml`; in `mise.toml` it is ignored.
- Executable bits are tracked in git (`git update-index --chmod=+x`). Symlinks show the source's mode.
- Exceptions, copied with 0600 instead of linked: `~/.config/karabiner/karabiner.json`, `~/.gemini/GEMINI.md`.
- Directory modes (`~/.config/karabiner`, `~/.config/shelley` = 0700) are permissions-only `[dotfiles]` entries. On a new machine they take effect on the second `mise dot apply`, because the first one creates the directories after the permission step.

## Everyday commands

```sh
mise dot apply --dry-run      # preview
mise dot apply                # deploy everything out of date
mise dot add --changed        # copy edits of copy-mode files (karabiner.json, GEMINI.md) back to home/
mise bootstrap repos update   # clone / fast-forward ghostty-shaders ([bootstrap.repos])
```

Editing a symlinked file edits the repo directly; just commit. No re-add step.

## From the chezmoi workflow

| Task | chezmoi | mise dot |
|---|---|---|
| Change a config | edit `dot_config/...`, `chezmoi apply` | edit `~/.config/...` or `home/<group>/...` (same file), commit |
| Change a copy-mode file | same as above | edit live, then `mise dot add <target>`; or edit `home/`, then `mise dot apply` |
| Start managing a file | `chezmoi add` | `mise dot add --group <group> <target>` |
| Stop managing a file | delete the source | delete it from `home/`, then `mise dot apply` (removes the stale link) |
| Record a change a tool made | `chezmoi re-add` | see below |

A tool or app that changed a live file:

1. It wrote through the symlink (verified for `mise use -g`): the change is already in `home/`. `git diff`, then commit.
2. It replaced the symlink with a real file: `mise dot apply` stops with "refusing to overwrite existing files", and `mise run verify-migration` shows `not link`. Run `mise dot add <target>`.
3. A copy-mode file (karabiner.json after a Karabiner-Elements GUI edit): `mise dot add --changed`.

To tell 1 from 2 after an app saves: `git status` shows a diff in case 1; in case 2 it shows nothing and the target is no longer a symlink.

Use `mise run mise-dot-status` in place of `chezmoi status`. It runs `git status --short -- home/` and `mise dot apply --dry-run`. `mise dot diff` shows the content diff of copy-mode files. To keep the repo version instead of the live one: `git restore <file>` in case 1, `mise dot apply --force <target>` in case 2, `mise dot apply` in case 3. After `git pull`, run `mise dot apply` only if a copy-mode file changed or files were added or removed; symlinked files update at once.

## Add a new config file

```sh
mise dot add --group common ~/.config/newapp/conf.toml   # or --group macos / linux
```

This copies the file into `home/<group>/...` and replaces it with a symlink. A file inside a group needs no new `mise.toml` entry. Pick the group by where the app runs.

## "refusing to overwrite existing files"

`mise dot apply` refuses when the target is a real file instead of the expected symlink. Usual cause: the app saved by writing a new file and renaming it over the symlink, so the edit is in `~` and not in the repo.

1. Compare: `diff ~/<path> home/<group>/<path>`.
2. Keep the live version: `mise dot add ~/<path>`. This copies it into the source and links it again.
3. Keep the repo version instead: `mise dot apply --force <target>` (backs up the live file in mise's state dir).

## Checking the migration

`mise run verify-migration` (`scripts/verify-migration.sh`) renders the last chezmoi-era commit with chezmoi into a temp dir and compares every file with `~`. Content and mode must match, and each file must be a symlink into `home/`, except the copy-mode entries in `mise.toml`. It prints `PASS` or one `FAIL` line per problem, then exits 1. Before the migration on a machine, it reports only `not link` lines.

## Pitfalls

- Live configs are symlinks into this checkout. `git switch` here changes them at once, and a branch without `home/` leaves every link dangling. Keep this checkout on main; use `git worktree` for other branches.
- Rolling back to chezmoi: check out a commit that still has `dot_config/`, then `chezmoi apply --force`. It replaces the symlinks, even dangling ones, with real files.
- `mise dot apply` overwrites live edits to copy-mode files. It only warns ("was edited since mise last wrote it"), and `--yes` does not stop for it. Run `mise dot add --changed` first.
- Never `--force` without reading the conflict list: on a home-manager machine a conflict can be a home-manager symlink. Do not put files home-manager owns under `home/`.
- Do not run `mise dot apply` on proxmox-* hosts. They are Linux, so they would get `common` + `linux`.
- `mise dot apply` does not clone `[bootstrap.repos]`; use `mise bootstrap repos apply|update`.
- `mode = "track"` and history (`mise dot track/history/rollback`) only work from the global config, not this project `mise.toml`.
- Do not run `chezmoi apply`: there is no ignore file any more, so it would copy the whole repo into `~`.
