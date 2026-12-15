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

# Symlink
mkdir -p ~/.config/{fish,tmux,alacritty,git,ghostty,cmux,wezterm,navi,zed,yazi,mise,lazygit,sketchybar}
mkdir -p ~/.config/fish/{completions,conf.d}
ln -s (PWD)/.config/fish/config.fish ~/.config/fish/
ln -s (PWD)/.config/fish/fish_plugins ~/.config/fish/
ln -s (PWD)/.config/fish/conf.d/abbr.fish ~/.config/fish/conf.d/
ln -s (PWD)/.config/fish/conf.d/git-ws.fish ~/.config/fish/conf.d/
ln -s (PWD)/.config/fish/conf.d/history-filter.fish ~/.config/fish/conf.d/
ln -s (PWD)/.config/fish/completions/aws-vault.fish ~/.config/fish/completions/
ln -s (PWD)/.config/fish/completions/container-use.fish ~/.config/fish/completions/
ln -s (PWD)/.config/git/config ~/.config/git/
ln -s (PWD)/.config/git/aliases ~/.config/git/
ln -s (PWD)/.config/git/allowed_signers ~/.config/git/
ln -s (PWD)/.config/git/hooks ~/.config/git/
ln -s (PWD)/.config/ghostty/config ~/.config/ghostty/
ln -s (PWD)/.config/cmux/settings.json ~/.config/cmux/
ln -s (PWD)/.config/wezterm/wezterm.lua ~/.config/wezterm/
ln -s (PWD)/.config/wezterm/balance.lua ~/.config/wezterm/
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

# Espanso
ln -s (PWD)/espanso/match/dev.yml (espanso path config)/match/
ln -s (PWD)/espanso/config/default.yml (espanso path config)/config/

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

#
# Agent Skills
#

# Dev
npx skills add obra/superpowers
npx skills add mattpocock/skills
npx skills add https://github.com/cursor/plugins --skill unslop
npx skills add https://github.com/iwasa-kosui/tanteki --skill tanteki
npx skills add https://github.com/cloudflare/security-audit-skill --skill security-audit
npx skills add https://github.com/marycache/imozuru --skill imozuru

# Git
npx skills add https://github.com/github/awesome-copilot --skill gh-cli
npx skills add https://github.com/github/awesome-copilot --skill git-commit

# Design
npx skills add https://github.com/vercel-labs/agent-skills --skill web-design-guidelines
npx skills add https://github.com/anthropics/skills --skill frontend-design
npx skills add https://github.com/nextlevelbuilder/ui-ux-pro-max-skill --skill ui-ux-pro-max

# React
npx skills add https://github.com/vercel-labs/agent-skills --skill vercel-react-best-practices
npx skills add https://github.com/vercel-labs/agent-skills --skill vercel-composition-patterns

# Database
npx skills add https://github.com/supabase/agent-skills --skill supabase-postgres-best-practices

# Visualize
npx skills add https://github.com/humanlayer/skills --skill show-me
npx skills add https://github.com/cathrynlavery/diagram-design --skill diagram-design
npx skills add https://github.com/mathbullet/skills --skill html
npx skills add tt-a1i/archify
npx skills add mizchi/explainer
```

このリポジトリでは、[BetterLeaks](https://github.com/betterleaks/betterleaks) でコミット前にステージ済みの変更を検査します。通常の `git commit`、`cc`、`cce` のいずれでも実行され、秘密情報の検出時や検査の実行エラー時はコミットを中止します。検出した値はマスクし、キーの有効性を確認する外部 API 通信は行いません。

クローン後は `mise install betterleaks` と `git config --local core.hooksPath .githooks` を実行してください。フックを回避するコミットや GitHub 上の直接編集には適用されません。既存の履歴を検査する場合は `betterleaks git --redact --verbose --validation=false` を実行します。
