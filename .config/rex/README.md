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
| `Shift+A` | Codex / Claude Code を起動。Issue・PR からも開始できる |
| `d` / `Shift+D` | 変更をレビュー / 取り込み済みの worktree を選んで整理 |
| `v` / `Shift+V` | dffy をフローティング表示・最小化 / 分割ペインで変更を監視 |
| `Shift+R` | Review Block をフローティング表示・最小化 |
| `Shift+C` | 現在の worktree のコミット方法を選択 |
| `p` / `s` | セッション・タブ・ペインを横断検索 / アクティビティを表示 |
| `m` / `o` | 未読マークを切り替え / 他のセッションを折りたたむ |
| `w` / `,` | セッションを切り替え / 名前を変更 |
| `n` / `Shift+N` | 次 / 前のセッションに移動 |
| `g` | ghq のリポジトリを選んでセッションを開く |
| `b` / `Shift+B` | Worktrunk の一覧を開く / デフォルトブランチから worktree を作成 |
| `.` | 直前の worktree に戻る |
| `Shift+P` | GitHub の PR を選んで worktree を開く |
| `t` | fish をフローティング表示。同じキーで最小化・再表示 |
| `Enter` | コピーモードに入る |
| `f` | 最近の履歴から URL や `.`、`_`、`-` を含む単語を選んでコピー |
| `y` / `Shift+Y` | 直前の出力のみ / 入力と出力をコピー |
| `a` | 端末に `Ctrl+A` を送信 |

`Ctrl+H/J/K/L` で、コマンドの実行中も左・下・上・右の Rex ペインに移動できる。
隣にペインがなければ、反対側に折り返さず、キーをそのままアプリに渡す。
隣にペインがあってもアプリにキーを送りたいときは `Ctrl+A → Ctrl+H/J/K/L` を使う。

Neovim ではエディタのキー操作を優先する。ノーマルモードではまずエディタ内の分割を移動し、
端で同じキーを押すと隣の Rex ペインに移る。分割を飛ばして移動するには `Ctrl+A → h/j/k/l` を使う。

## リポジトリと worktree

`Ctrl+A → g` でリポジトリを開く。`Ctrl+A → b` で、現在のペインのリポジトリにある
worktree を選ぶ。直前に開いたものを先頭に表示し、現在地、未コミットの追加・削除行数、
コンフリクト、ロック状態を右側に表示する。星はメインの worktree を示す。

入力欄にはブランチ名、PR 番号（`#123`）、デフォルトブランチ（`^`）、直前の worktree（`-`）を
直接入力できる。入力した文字列をそのまま使う候補を選ぶと、Worktrunk が該当する worktree を開く。
一覧の末尾からは次の操作も選べる。

| 項目 | 操作 |
| --- | --- |
| Open Branch | ローカルブランチと取得済みのリモートブランチを最新コミットの件名で見分けて開く |
| Open Pull Request | GitHub のオープン PR を最大 100 件表示。タイトル、ブランチ、作成者、ドラフト状態を確認して選ぶか、番号を直接入力する |
| Create Worktree | デフォルトブランチから作成する。ローカルに同名ブランチがあればそれを開く |
| Create Worktree from Current HEAD | 現在のコミットから作成する。未コミットの変更は引き継がない |
| Preview Cleanup | `wt step prune --dry-run` の候補と理由を確認する。選択しても削除しない |

PR 一覧の取得には認証済みの `gh` を使う。Rex からの切り替えは `wt switch --no-cd --no-hooks` で行い、
元のペインはそのまま残す。現在の fish で移動するには `wt switch`、ghq のリポジトリを選ぶには `Ctrl+G` を使う。

各 worktree に1つのセッションを割り当てる。GitHub のセッション名は `github.com/` を省き、
`sho918/dotfiles` のように表示する。追加の worktree では末尾に `@ブランチ名` が付く。
初回は従来の名前でも既存のセッションを引き継ぎ、以後はパスとセッション ID で照合する。
名前を変えても同じセッションに戻れる。
対応表は `$XDG_STATE_HOME/rex/projects.json`（既定は `~/.local/state/rex/projects.json`）に保存する。

## エージェントを起動する

`Ctrl+A → Shift+A` で **Start Agent** を開く。最後の入力欄に作業指示を入れて **Start** を選ぶ。
空欄なら指示なしで起動する。途中で `Esc` を押すと worktree やタブを作らずに終了する。

| 項目 | 起動先 |
| --- | --- |
| Codex / Claude Code · New Worktree | 指定したブランチのセッション。新規ブランチはデフォルトブランチから作成 |
| Codex / Claude Code · Current Worktree | 現在の worktree のルートを開いた新しいタブ |
| From GitHub Issue | Issue とエージェントを選び、ブランチ名（初期値は `issue-番号`）と指示を編集 |
| From Pull Request | PR とエージェントを選び、PR のブランチでレビューを開始 |

GitHub の一覧では番号も直接入力できる。対象のセッションがすでにあれば新しいタブを追加する。

## 変更をレビューする

`Ctrl+A → d` で **Review Changes** を開く。**Branch Diff** は `wt step diff` を実行し、
デフォルトブランチとの分岐点からの変更を、未コミット・未追跡のファイルも含めて表示する。
**Working Changes** は未ステージの差分、**Staged Changes** はステージ済みの差分、
**Recent Commits** は直近 40 件の履歴を表示する。
**Open Pull Request** で現在のブランチの PR をブラウザで開ける。
**Open in Neovim** は新しいタブで `nvim +CodeDiff` を実行する。

### dffy

`Ctrl+A → v` でフローティングペインを開く。
同じキーで最小化すると次回も同じ位置から読めるが、`q` で終了すると位置はリセットされる。
`Ctrl+A → Shift+V` は作業中のペインを分割して差分を監視する。
`Ctrl+A → Shift+R` はセッション内のエージェントと指摘を一覧する。同じキーで最小化・再表示できる。
ファイル移動や行ごとのコメント操作は [dffy の操作ガイド](../dffy/README.md) を参照。

`Ctrl+A → d` の次の項目は新しいタブで実行する。

| 項目 | 操作 |
| --- | --- |
| Watch Changes | 未追跡ファイルを含む未コミットの変更を監視する |
| Take Checkpoint | 作業中の状態をローカルに保存する。HEAD とステージは変わらない |
| Since Checkpoint | 直近の保存時点からの変更だけを表示する |
| Review Pull Request | 認証済みの `gh` を使って GitHub の PR を dffy で開く |

Codex に依頼する直前に **Take Checkpoint** を選び、作業後に **Since Checkpoint** で差分を確認する。
行に `c` でコメントを残し、[Codex に修正を依頼する](../dffy/README.md#codex)。

`Cmd+Shift+P` で「Dffy」を検索すると、現在のペインのリポジトリを対象に次の操作を選べる。

| パレットの項目 | 操作 |
| --- | --- |
| Toggle / Review Changes | フローティング表示の切り替え / 分割ペインで変更を監視 |
| Review This Branch | デフォルトブランチとの分岐点から未コミット分を含めて比較 |
| Take Checkpoint / Since Checkpoint | [チェックポイント](../dffy/README.md#チェックポイント) を保存 / 保存後の差分を分割ペインで表示 |
| Go to File… / Go to Thread… | 変更ファイル / コメントを選んで差分を開く |
| Open Threads… | 未解決のコメントを一覧し、返信や解決を行う |
| Pull Requests… | GitHub の PR を dffy で開く |
| Review with Agent… | 対応するエージェントにレビューを依頼 |
| Show Review Block | `Ctrl+A → Shift+R` と同じ。[作業状況と指摘の一覧](../dffy/README.md#review-block) の表示を切り替える。Rex Server 1.1 系が必要 |

## worktree を整理する

`Ctrl+A → Shift+D` で **Cleanup Worktrees** を開く。対象を複数選び、`Cmd+Enter` で確認画面に進む。
パスと終了予定のセッションを確認し、**Remove** を選ぶと worktree を削除する。
**ローカルブランチは残るが、worktree 内の Git 管理外の除外ファイル（例 `.env`）は削除される。**

- `wt step prune --dry-run` の取り込み済み候補を使う。既定では作成から 1 日未満のものは含まれない。
- メイン、現在地、変更あり、ロック中、detached HEAD、使用中の worktree は対象外。
  使用状況は Rex の対応表と `lsof` で取得できる自分のプロセスの作業ディレクトリで判定する。
- シェルを含む全端末が終了したセッションだけ **Close finished session** と表示し、削除後に閉じる。
  起動中のシェルやサーバーは停止しない。選択後に候補や HEAD が変わった場合は削除を中止する。
- `Ctrl+A → b` の **Preview Cleanup** は従来どおり確認専用。ブランチ単体の候補なども表示する。

## コミット

`Ctrl+A → Shift+C` で **Commit Changes** を開く。現在のペインがある worktree を対象に、
選択したコマンドを新しいタブで実行する。終了後もタブに結果が残る。`Esc` で選択を取り消せる。

| 項目 | 処理 |
| --- | --- |
| Auto Commit（Japanese / English） | `wt cc` / `wt cce` で Codex が変更を目的ごとに分けてコミット |
| Single Commit | 未追跡ファイルを含む全変更を1つのコミットにまとめる。メッセージは日本語 |
| Preview Commit Message | Single Commit と同じ範囲のメッセージを生成して表示。ステージもコミットもしない |

プレビュー後に Single Commit を選ぶと、メッセージは再生成される。
[コマンドと設定](../../README.md#コミット)も参照。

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
