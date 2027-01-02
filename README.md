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
```

```fish
# Karabiner-Elements
mkdir -p ~/.config/karabiner
if not test -e ~/.config/karabiner/karabiner.json
    cp -n .config/karabiner/karabiner.json ~/.config/karabiner/
end

# Symlink
mkdir -p ~/.config/{fish,git,worktrunk,tinycast,zed,mise}
mkdir -p ~/.config/fish/conf.d
ln -s (PWD)/.config/fish/config.fish ~/.config/fish/
ln -s (PWD)/.config/fish/fish_plugins ~/.config/fish/
ln -s (PWD)/.config/fish/conf.d/abbr.fish ~/.config/fish/conf.d/
ln -s (PWD)/.config/fish/conf.d/worktrunk.fish ~/.config/fish/conf.d/
ln -s (PWD)/.config/fish/conf.d/history-filter.fish ~/.config/fish/conf.d/
ln -s (PWD)/.config/fish/conf.d/rex.fish ~/.config/fish/conf.d/
ln -s (PWD)/.config/git/config ~/.config/git/
ln -s (PWD)/.config/git/aliases ~/.config/git/
ln -s (PWD)/.config/git/allowed_signers ~/.config/git/
ln -s (PWD)/.config/worktrunk/config.toml ~/.config/worktrunk/
ln -s (PWD)/.config/worktrunk/commit.fish ~/.config/worktrunk/
ln -s (PWD)/.config/tinycast/settings.json ~/.config/tinycast/
ln -s (PWD)/.config/rex ~/.config/
ln -s (PWD)/.config/television ~/.config/
ln -s (PWD)/.config/mise/config.toml ~/.config/mise/
ln -s (PWD)/.config/zed/settings.json ~/.config/zed/
ln -s (PWD)/.config/zed/keymap.json ~/.config/zed/
ln -s (PWD)/.config/nvim ~/.config/
ln -s (PWD)/.config/stylua.toml ~/.config/stylua.toml
ln -s (PWD)/.bashrc ~/.bashrc
ln -s (PWD)/.tool-versions ~/.tool-versions

# Install the plugins listed in fish_plugins
curl -sL https://raw.githubusercontent.com/jorgebucaran/fisher/main/functions/fisher.fish | source && fisher update

# Worktrunk
touch ~/.config/git/ignore
grep -qxF '/.worktrees/' ~/.config/git/ignore || printf '\n/.worktrees/\n' >> ~/.config/git/ignore
wt config shell install fish
git-surgeon install-skill --codex

# Mise
mise install

# Enable BetterLeaks before commits in this repository
git config --local core.hooksPath .githooks
```
