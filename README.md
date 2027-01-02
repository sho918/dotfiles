```bash
# Enable key repeat on macOS
defaults write -g ApplePressAndHoldEnabled -bool false

# Install Command Line Tools
xcode-select --install

# Install Rosetta
sudo softwareupdate --install-rosetta

# Install Homebrew
/bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"

# Install packages from Brewfile
brew bundle

# Change the default shell to fish
echo /opt/homebrew/bin/fish | sudo tee -a /etc/shells
chsh -s /opt/homebrew/bin/fish
```

```fish
# Copy the Karabiner-Elements config if missing
mkdir -p ~/.config/karabiner
if not test -e ~/.config/karabiner/karabiner.json
    cp -n .config/karabiner/karabiner.json ~/.config/karabiner/
end

# Symlink dotfiles and the dffy skill
mkdir -p ~/.config/{fish,git,worktrunk,tinycast,zed,mise,dffy} ~/.agents/skills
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
ln -s (PWD)/.config/dffy/config ~/.config/dffy/
ln -s (PWD)/.config/dffy/skills/dffy ~/.agents/skills/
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

# Ignore .worktrees directories and set up Worktrunk for fish
touch ~/.config/git/ignore
grep -qxF '/.worktrees/' ~/.config/git/ignore || printf '\n/.worktrees/\n' >> ~/.config/git/ignore
wt config shell install fish

# Install the Git Surgeon skill for Codex
git-surgeon install-skill --codex

# Install tools with mise
mise install

# Enable BetterLeaks before commits in this repository
git config --local core.hooksPath .githooks
```
