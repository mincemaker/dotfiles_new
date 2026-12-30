# dotfiles

Mac と CachyOS で使う設定ファイルです。Ghostty や OpenCode のように両方で使うツールの設定と、Mac 向けの SketchyBar、Paneru、Karabiner-Elements、Linux 向けの niri、rofi の設定を置いています。

配置には `mise dot` を使い、`home/<group>/` 以下のファイルを `~` にシンボリックリンクします。グループは `common`、`macos`、`linux` の 3 つです。`common` はすべてのマシンに入ります。`macos` と `linux` のどちらが入るかは、`.miserc.toml` の `auto_env` で読み込まれる `mise.<os>.toml` で決まります。

## 使い方

次のコマンドで配置します。

```sh
mise dot add --changed       # コピーで置いたファイルの変更を先に取り込む
mise dot apply --dry-run
mise dot apply
mise bootstrap repos update  # ghostty-shaders を clone または更新する
```

コピーで置いているのは karabiner.json と GEMINI.md だけです。ほかのファイルはすべてシンボリックリンクです。

- 新しいマシンでは、ディレクトリが 0700 になるのは 2 回目の `mise dot apply` から
- proxmox-* は Linux と判定されて `common` と `linux` が入るので対象外

詳しい手順は `skills/mise-dot/SKILL.md` を参照してください。

## chezmoi との違い

ほとんどのファイルはシンボリックリンクなので、`~/.config/...` を編集すれば `home/<group>/...` も変わります。`chezmoi add` や `chezmoi apply` は要らなくなり、編集したらコミットするだけです。

| 作業 | chezmoi | mise dot |
|---|---|---|
| 設定を変える | `dot_config/` を編集して `chezmoi apply` | `~/.config/...` か `home/<group>/...` を編集してコミット |
| コピーのファイルを変える | 同上 | 実際のファイルを編集して `mise dot add <target>`、`home/` 側を編集したときは `mise dot apply` |
| 管理に加える | `chezmoi add` | `mise dot add --group <group> <target>` |
| 管理から外す | ソースを削除 | `home/` から削除して `mise dot apply`、残ったリンクも消える |
| ツールの変更を取り込む | `chezmoi re-add` | 次の節を参照 |

### アプリがファイルを書き換えたとき

対処は書き換え方によって変わります。アプリが保存したあとに `git status` で差分が出れば 1、出なければ 2 です。

1. シンボリックリンクの先を書き換えた場合: 変更は `home/` に入っているので、`git diff` で確認してコミット
2. シンボリックリンクを普通のファイルに置き換えた場合: `mise dot add <target>` で取り込んでシンボリックリンクを再作成
3. コピーで置いた karabiner.json と GEMINI.md: `mise dot add --changed` でまとめて取り込み

2 のとき、`mise dot apply` は「refusing to overwrite existing files」で止まります。`mise use -g` は 1 の書き換え方をします。Karabiner-Elements の GUI で設定を変えたときは 3 です。

変更を捨ててリポジトリの内容に戻すときは、次のコマンドを実行します。

- 1 の場合: `git restore <file>`
- 2 の場合: `mise dot apply --force <target>`
- 3 の場合: `mise dot apply`

### 状態の確認

`chezmoi status` の代わりに使う `mise run mise-dot-status` は、`home/` の未コミットの変更と配置のずれを表示します。コピーのファイルの中身の差分は `mise dot diff` で確認できます。

`git pull` のあとに `mise dot apply` が必要なのは、コピーのファイルが変わったときと、ファイルが増えたり減ったりしたときだけです。

## chezmoi からの移行

chezmoi で配置していた Mac と CachyOS で、1 台ずつ作業します。mise 2026.12 以降が必要です。

1. 移行前の main のまま `chezmoi status` を実行し、`M` のファイルを `chezmoi re-add <file>` で取り込んでコミット
2. `git pull` で移行後の main に更新
3. `mise trust --all` を実行してから `mise dot apply --dry-run` で chezmoi の置いたファイルの衝突一覧を表示
4. 一覧に `/nix/store` を指すシンボリックリンクがあれば、Home Manager の置いたファイルなので、そのファイルを `home/` から除外
5. `mise dot apply --force` でシンボリックリンクに置き換え、元のファイルは mise の state ディレクトリへ退避
6. 2 回目の `mise dot apply` で、`~/.config/karabiner` と `~/.config/shelley` に 0700 を付与
7. `mise dot apply --dry-run` の出力が `mise files: all files are applied` であることを確認
8. `mise run verify-migration` の出力の先頭が `PASS` であることを確認

`verify-migration` は、移行前のコミットを chezmoi で一時ディレクトリに展開し、すべてのファイルを `~` と比べます。中身とパーミッションが一致し、コピーで置いたファイル以外が `home/` へのシンボリックリンクになっていれば `PASS` です。問題があれば、1 件ごとに `FAIL` の行が出ます。

ghostty-shaders は chezmoi で clone 済みなので、そのまま使えます。

すべてのマシンの移行が終わるまで、chezmoi と `~/.config/chezmoi/` は削除しないでください。

### 切り戻し

移行前のコミットを checkout してから、`chezmoi apply --force` を実行します。シンボリックリンクは、リンク切れのものも含めて普通のファイルに戻ります。
