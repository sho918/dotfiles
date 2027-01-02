```bash
# Apple
defaults write -g ApplePressAndHoldEnabled -bool false

# Install Command Line Tools
xcode-select --install

# Install rosetta
sudo softwareupdate --install-rosetta

# Install brew
/bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"

# Install brew packages
brew bundle

# Change default shell to fish
echo /opt/homebrew/bin/fish | sudo tee -a /etc/shells
chsh -s /opt/homebrew/bin/fish

# Install tmux plugin manager (Press `prefix + I` to install plugins)
git clone https://github.com/tmux-plugins/tpm ~/.tmux/plugins/tpm

# Install fisher
curl -sL https://raw.githubusercontent.com/jorgebucaran/fisher/main/functions/fisher.fish | source && fisher install jorgebucaran/fisher
fisher update

# BetterLeaks
mise install betterleaks
git config --local core.hooksPath .githooks

# Symlink
mkdir -p ~/.config/{fish,tmux,alacritty,git,worktrunk,ghostty,cmux,tinycast,wezterm,navi,zed,yazi,mise,lazygit,sketchybar}
mkdir -p ~/.config/fish/{completions,conf.d}
ln -s (PWD)/.config/fish/config.fish ~/.config/fish/
ln -s (PWD)/.config/fish/fish_plugins ~/.config/fish/
ln -s (PWD)/.config/fish/conf.d/abbr.fish ~/.config/fish/conf.d/
ln -s (PWD)/.config/fish/conf.d/worktrunk.fish ~/.config/fish/conf.d/
ln -s (PWD)/.config/fish/conf.d/history-filter.fish ~/.config/fish/conf.d/
ln -s (PWD)/.config/fish/conf.d/rex.fish ~/.config/fish/conf.d/
ln -s (PWD)/.config/fish/completions/aws-vault.fish ~/.config/fish/completions/
ln -s (PWD)/.config/fish/completions/container-use.fish ~/.config/fish/completions/
ln -s (PWD)/.config/git/config ~/.config/git/
ln -s (PWD)/.config/git/aliases ~/.config/git/
ln -s (PWD)/.config/git/allowed_signers ~/.config/git/
ln -s (PWD)/.config/git/hooks ~/.config/git/
ln -s (PWD)/.config/worktrunk/config.toml ~/.config/worktrunk/
ln -s (PWD)/.config/worktrunk/commit.fish ~/.config/worktrunk/
ln -s (PWD)/.config/ghostty/config ~/.config/ghostty/
ln -s (PWD)/.config/cmux/settings.json ~/.config/cmux/
ln -s (PWD)/.config/tinycast/settings.json ~/.config/tinycast/
ln -s (PWD)/.config/wezterm/wezterm.lua ~/.config/wezterm/
ln -s (PWD)/.config/wezterm/balance.lua ~/.config/wezterm/
ln -s (PWD)/.config/rex ~/.config/
ln -s (PWD)/.config/navi/config.yaml ~/.config/navi/
ln -s (PWD)/.config/navi/cheats ~/.config/navi/cheats
ln -s (PWD)/.config/television ~/.config/
ln -s (PWD)/.config/yazi/flavors ~/.config/yazi/flavors
ln -s (PWD)/.config/yazi/theme.toml ~/.config/yazi/
ln -s (PWD)/.config/mise/config.toml ~/.config/mise/
ln -s (PWD)/.config/lazygit/config.yml ~/.config/lazygit/
ln -s (PWD)/.config/zed/settings.json ~/.config/zed/
ln -s (PWD)/.config/zed/keymap.json ~/.config/zed/
ln -s (PWD)/.config/nvim ~/.config/
ln -s (PWD)/.config/sketchybar ~/.config/
ln -s (PWD)/.config/stylua.toml ~/.config/stylua.toml
ln -s (PWD)/.bashrc ~/.bashrc
ln -s (PWD)/.ideavimrc ~/.ideavimrc
ln -s (PWD)/.tool-versions ~/.tool-versions

# Worktrunk
touch ~/.config/git/ignore
grep -qxF '/.worktrees/' ~/.config/git/ignore || printf '\n/.worktrees/\n' >> ~/.config/git/ignore
wt config shell install fish
git-surgeon install-skill --codex

# Mise
mise install

# Enable secret scanning before commits in this repository
git config --local core.hooksPath .githooks

# gh
gh extension install dlvhdr/gh-dash

# Claude Code
mkdir -p ~/.claude
ln -s (PWD)/.claude/settings.json ~/.claude/

# Codex
mkdir -p ~/.codex
ln -s (PWD)/.codex/config.toml ~/.codex/
```

[Rex の初期設定とキーバインド](.config/rex/README.md)

## Worktrunk

[Worktrunk](https://worktrunk.dev/#install) のシェル連携を導入したら、新しい fish で `wt config show` を実行する。
`Shell integration active` と表示されれば、切り替えと同時に作業ディレクトリも移動する。
新規 worktree はメインのリポジトリ直下に作成する。たとえば `feature/login` は `.worktrees/feature-login` になる。

| 操作 | fish での入力 | Worktrunk |
| --- | --- | --- |
| ローカルブランチと PR・CI の状況を表示 | `git b` | `wt list --branches --full` |
| ローカル・リモートから選択 | `git co` | `wt switch --branches --remotes` |
| 既存ブランチを開く | `git co feature/login` | `wt switch feature/login` |
| 新しいブランチと worktree を作成 | `git cow feature/login` | `wt switch --create feature/login` |
| デフォルトブランチに戻る | `git main` / `git master` | `wt switch ^` |
| 削除候補を確認 | `git cleanup` | `wt step prune --dry-run` |

作成元はデフォルトブランチ。現在のブランチから作る場合は `git cow feature/login --base=@` を使う。
PR 番号から開くには `wt switch pr:123`、直前の worktree に戻るには `wt switch -` を使う。

`git cleanup` は候補の表示だけで終了する。候補を確認してから `wt step prune` を実行すると、
デフォルトブランチに取り込み済みの worktree とブランチを確認なしで削除する。

### コミット

fish で `cc` と入力すると `wt cc`（日本語）、`cce` は `wt cce`（英語）に展開される。
Codex CLI と `git-commit`、`git-surgeon` スキルを使う。Codex が変更を目的ごとに分け、
同じファイルに複数の変更が混在するときは [Git Surgeon](https://github.com/raine/git-surgeon) で
必要な差分だけをステージする。コミットが失敗したら停止し、予定していたメッセージを表示するよう指示している。

`wt step commit` は未追跡ファイルを含む変更をまとめてコミットする。ステージ済みの変更に絞るには
`--stage=none` を付ける。`--dry-run` でもメッセージ生成のために差分を Codex に渡すが、
ステージもコミットもしない。本実行で生成に失敗したときは `git status` でステージ状態を確認する。
Worktrunk のメッセージ生成設定は `wt merge` で生成するメッセージにも適用される。
