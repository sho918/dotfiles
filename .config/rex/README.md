# Rex for Mac

[セットアップ手順](../../README.md)に従い、`~/.config/rex` と
`~/.config/fish/conf.d/rex.fish` をリンクする。
Rex で新しい fish を開き、`Cmd+Shift+P` から **Apply Dotfiles Appearance** を初回に実行する。
Catppuccin Mocha を読み込み、ダーク表示、UDEV Gothic 35NF の 14pt、合字オフ、
ツールバーのホバー表示を設定する。ペインの余白は左右 12、上下 8。Remote Control は不要。
透明度とぼかしはこの設定に含めていない。

続けて同じパレットから **Apply Dotfiles Workflow** を実行する。
キー候補の表示を有効にし、終了確認を Automatic に設定する。
左右の Option キーは Alt として送信する。Neovim では `Option+H/V/I` で
内蔵ターミナルを下・右・フローティングで開閉できる。
アクティビティは優先度順に並ぶ。`Cmd+.` で通常のサイドバーに戻れる。
Settings → Interface では **Vim motions in list search fields** をオンにすると
検索候補を `Ctrl+J/K` で移動できる。閉じたペインの復元期限は Closing → Time limit で設定する。

Lua の変更は `rex config check` で確認し、`rex config reload` で反映する。
fish の変更は新しいシェルから有効になる。

## キーバインド

先に `Ctrl+A` を押してから、表のキーを押す。

| キー | 操作 |
| --- | --- |
| `-` / `\` | 下 / 右に分割 |
| `h` / `j` / `k` / `l` | 左 / 下 / 上 / 右のペインに移動 |
| `Tab` / `z` | 次のペインに移動 / 最大化を切り替え |
| `=` / `Shift+=` | どちらも全体の分割を均等化 |
| `r` | リサイズを開始。続けて `h/j/k/l` で調整し、`Enter` または `Esc` で終了 |
| `Space` | 一覧から選んだペインと位置を交換 |
| `[` / `]` | タブやセッションをまたいで移動履歴を戻る / 進む |
| `c` / `u` | 新しいタブを開く / 直近に閉じたペインを復元 |
| `p` / `s` | セッション・タブ・ペインを横断検索 / アクティビティを表示 |
| `m` / `o` | 未読マークを切り替え / 他のセッションを折りたたむ |
| `w` / `,` | セッションを切り替え / 名前を変更 |
| `n` / `Shift+N` | 次 / 前のセッションに移動 |
| `g` | ghq のリポジトリを選んでセッションを開く |
| `b` / `Shift+B` | 現在のリポジトリの worktree を選択 / ブランチ名を入力して作成 |
| `Shift+G` / `t` | Lazygit / fish をフローティング表示。同じキーで最小化・再表示 |
| `Enter` | コピーモードに入る |
| `f` | 最近の履歴から URL や `.`、`_`、`-` を含む単語を選んでコピー |
| `y` / `Shift+Y` | 直前の出力のみ / 入力と出力をコピー |
| `a` | 端末に `Ctrl+A` を送信 |

Neovim のノーマルモードでは `Ctrl+H/J/K/L` でエディタ内の分割を移動し、
端で同じキーを押すと隣の Rex ペインに移る。反対側には折り返さない。
fish でも隣にペインがあれば同じキーで移動し、なければ通常の fish の操作になる。
他のアプリからの移動や Neovim 内の分割を飛ばすときは `Ctrl+A → h/j/k/l` を使う。

## リポジトリと worktree

`Ctrl+A → g` でリポジトリを開く。`Ctrl+A → b` では現在のペインの作業ディレクトリを基に、
同じリポジトリの worktree をブランチ名とパスで選べる。
`Ctrl+A → Shift+B` は `git ws new <branch> --no-init` を実行し、その worktree を開く。
リポジトリ固有の初期化コマンドは実行しない。すでに開いているブランチなら既存の worktree に戻る。
現在のシェルでディレクトリだけを変更するときは fish の `Ctrl+G` を使う。

各 worktree に1つのセッションを割り当てる。GitHub のセッション名は `github.com/` を省き、
`sho918/dotfiles` のように表示する。追加の worktree では末尾に `@ブランチ名` が付く。
初回は従来の名前でも既存のセッションを引き継ぎ、以後はパスとセッション ID で照合する。
名前を変えても同じセッションに戻れる。
対応表は `$XDG_STATE_HOME/rex/projects.json`（既定は `~/.local/state/rex/projects.json`）に保存する。

## Codex と Claude Code

Rex の公式 Skill と起動フックを導入し、エージェントによるセッションの自動命名を無効にする。

```sh
rex skill setup --agent codex --agent claude --session-naming=false
rex skill status
```

Rex 内で新しく起動したエージェントから有効になる。
**Apply Dotfiles Workflow** は、状態を報告するプログラムの作業中・入力待ち・エラー・完了をタブに表示する。
macOS の通知は入力待ちとエラーだけに絞り、通知音とアイドル状態の表示をオフにする。

## コマンドのコピー

ローカルの fish と theme-sankaku 用。プロンプトが戻ってから使う。
[fish の設定](../fish/conf.d/rex.fish)が直前の入力をシェル内に保持し、
Rex の履歴末尾 5,000 行と照合する。折り返しはつなぎ、右プロンプトと編集中の入力は除く。
出力が空のときに `Ctrl+A → y` を押すとクリップボードは空になる。

プロンプトの記号 `▹` を使って出力範囲を判断するため、出力に同じ記号があると
正しい範囲を判別できない場合がある。履歴の不足や入力の不一致を検出した場合は
クリップボードを変更しない。SSH 先や別のシェルでは `Ctrl+A → Enter` で範囲を選ぶ。
