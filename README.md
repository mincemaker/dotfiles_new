# Usage

`home/<group>/` の中身を `mise dot` で `~` に symlink する。
`common` は全マシンに入る。`macos` と `linux` は、`.miserc.toml` の `auto_env` で読まれる `mise.<os>.toml` が選ぶ。

```sh
mise dot add --changed       # copy で置いている karabiner.json と GEMINI.md の編集を先に戻す
mise dot apply --dry-run
mise dot apply
mise bootstrap repos update  # ghostty-shaders を clone または更新する
```

- 新しいマシンでは、ディレクトリの 0700 は 2 回目の `mise dot apply` で付く。
- proxmox-* では実行しない。Linux なので common と linux が入ってしまう。
- 詳しい手順は `skills/mise-dot/SKILL.md` にある。

## chezmoi 時代の管理からの移行

chezmoi で dotfiles を配置していた Mac と cachyos で、1 台ずつ行う。mise は 2026.12 以降が必要。

1. 移行前の main のまま、`chezmoi status` で `M` が出たファイルを `chezmoi re-add <file>` でリポジトリに取り込み、コミットする。
2. `git pull` で移行後の main にする。chezmoi が置いたファイルは普通のファイルのまま残る。
3. `mise trust` を実行し、`mise dot apply --dry-run` で衝突するファイルの一覧を見る。chezmoi が置いたファイルはすべてここに出る。
4. 一覧に `/nix/store` を指す symlink がないことを確かめる。あれば home-manager が置いたファイルなので、そのファイルを `home/` から外す。
5. `mise dot apply --force` で symlink に置き換える。元のファイルは mise の state ディレクトリにバックアップされる。
6. もう一度 `mise dot apply` を実行する。ここで karabiner と shelley のディレクトリに 0700 が付く。
7. `mise dot apply --dry-run` を実行し、何も変わらないことを確かめる。
8. `mise run verify-migration` を実行し、`PASS` と出ることを確かめる。移行前の commit を chezmoi で一時ディレクトリに配置し、その全ファイルが `~` と中身とパーミッションで一致して、`home/` への symlink になっているかを比べる。

ghostty-shaders は chezmoi が clone 済みなので、そのまま使える。

すべてのマシンで移行が終わるまでは、chezmoi も `~/.config/chezmoi/` も消さない。

切り戻すときは移行前のコミットを checkout してから `chezmoi apply --force` を実行する。symlink は、切れたものも含めて普通のファイルに戻る。
