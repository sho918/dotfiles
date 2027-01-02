#
# Homebrew
#
fish_add_path /opt/homebrew/bin
fish_add_path /opt/homebrew/sbin

# Linux Brew
if test -d "/home/linuxbrew/.linuxbrew"
    eval "$(/home/linuxbrew/.linuxbrew/bin/brew shellenv)"
end

#
# Home
#
set -x XDG_CONFIG_HOME "$HOME/.config"

#
# Television
#
if type -q tv
    tv init fish | source

    function tv_shell_history
        set -l current_prompt (commandline -cp)

        # Move to the next line so the prompt is not overwritten by tv.
        printf "\n"

        set -l output (
            tv fish-history \
                --input "$current_prompt" \
                --inline \
                --no-status-bar \
                --show-preview \
                --preview-header "Preview" \
                --preview-word-wrap
        )

        if test -n "$output"
            commandline -r "$output"
        end

        printf "\033[A"
        commandline -f repaint
    end

    function tv_ghq_cd
        if not type -q ghq
            commandline -f repaint
            return 1
        end

        set -l root (ghq root)
        set -l preview_command "eza --all --color=always $root/{}"
        if not type -q eza
            set preview_command "ls -la $root/{}"
        end

        set -l selected (
            tv \
                --source-command "ghq list" \
                --source-output "{}" \
                --preview-command "$preview_command" \
                --input-header "ghq" \
                --input-prompt "repo> " \
                --inline \
                --no-status-bar
        )

        if test -n "$selected"
            cd -- "$root/$selected"
        end

        commandline -f repaint
    end

    for mode in default insert
        bind --mode $mode ctrl-g tv_ghq_cd
    end
end

#
# Zoxide
#
zoxide init fish | source

#
# Direnv
#
direnv hook fish | source

#
# GPG
#
if isatty stdin
    set -gx GPG_TTY (tty)
end

#
# Pipx
#
fish_add_path $HOME/.local/bin

#
# mysql-client
#
set -l mysql_pkgconfig (brew --prefix)/opt/mysql-client/lib/pkgconfig
if test -d "$mysql_pkgconfig"; and not contains -- "$mysql_pkgconfig" $PKG_CONFIG_PATH
    set -gx PKG_CONFIG_PATH "$mysql_pkgconfig" $PKG_CONFIG_PATH
end
