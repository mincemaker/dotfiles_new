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

## chezmoi からの運用の変化

ほとんどのファイルは symlink なので、`~/.config/...` を直すことと `home/<group>/...` を直すことは同じになった。`chezmoi add` と `chezmoi apply` の往復はなくなり、直したらコミットするだけでよい。

| 作業 | chezmoi のとき | 今 |
|---|---|---|
| 設定を変える | `dot_config/` を直して `chezmoi apply` | `~/.config/...` か `home/<group>/...` を直してコミット |
| copy のファイルを変える | 同上 | 実際のファイルを直して `mise dot add <target>`。`home/` を直したときは `mise dot apply` |
| 管理に入れる | `chezmoi add` | `mise dot add --group <group> <target>` |
| 管理から外す | source を消す | `home/` から消して `mise dot apply`。残ったリンクも消える |
| ツールが変えたものを記録する | `chezmoi re-add` | 下の 3 通り |

ツールやアプリが実際のファイルを書き換えたときは、書き換え方で対応が分かれる。

1. symlink 越しに書き換えた場合は、変更はもう `home/` に入っている。`git diff` で見てコミットする。`mise use -g` はこの書き方をする。
2. symlink を普通のファイルに置き換えた場合は、`mise dot apply` が「refusing to overwrite existing files」で止まる。`mise dot add <target>` で取り込むと、symlink も作り直される。
3. copy で置いている karabiner.json と GEMINI.md は、`mise dot add --changed` でまとめて取り込む。Karabiner-Elements の GUI で設定を変えたときがこれにあたる。

アプリが保存したあと `git status` に差分が出れば 1、出なければ 2 と考えてよい。

`chezmoi status` の代わりに `mise run mise-dot-status` を実行する。`git status --short -- home/` で未コミットの変更を、`mise dot apply --dry-run` で配置のずれを確認する。copy のファイルの中身の違いは `mise dot diff` で見る。リポジトリの側を正とするときは、1 なら `git restore <file>`、2 なら `mise dot apply --force <target>`、3 なら `mise dot apply` を実行する。`git pull` のあとに `mise dot apply` が要るのは、copy のファイルが変わったときと、ファイルが増えたり減ったりしたときだけ。

## chezmoi 時代の管理からの移行

chezmoi で dotfiles を配置していた Mac と cachyos で、1 台ずつ行う。mise は 2026.12 以降が必要。

1. 移行前の main のまま、`chezmoi status` で `M` が出たファイルを `chezmoi re-add <file>` でリポジトリに取り込み、コミットする。
2. `git pull` で移行後の main にする。chezmoi が置いたファイルは普通のファイルのまま残る。
3. `mise trust --all` を実行し、`mise dot apply --dry-run` で衝突するファイルの一覧を見る。chezmoi が置いたファイルはすべてここに出る。
4. 一覧に `/nix/store` を指す symlink がないことを確かめる。あれば home-manager が置いたファイルなので、そのファイルを `home/` から外す。
5. `mise dot apply --force` で symlink に置き換える。元のファイルは mise の state ディレクトリにバックアップされる。
6. もう一度 `mise dot apply` を実行する。ここで karabiner と shelley のディレクトリに 0700 が付く。
7. `mise dot apply --dry-run` を実行し、何も変わらないことを確かめる。
8. `mise run verify-migration` を実行し、`PASS` と出ることを確かめる。移行前の commit を chezmoi で一時ディレクトリに配置し、その全ファイルが `~` と中身とパーミッションで一致して、`home/` への symlink になっているかを比べる。

ghostty-shaders は chezmoi が clone 済みなので、そのまま使える。

すべてのマシンで移行が終わるまでは、chezmoi も `~/.config/chezmoi/` も消さない。

切り戻すときは移行前のコミットを checkout してから `chezmoi apply --force` を実行する。symlink は、切れたものも含めて普通のファイルに戻る。
