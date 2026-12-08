# dive.sh fish config
# Gray suggestions while you type are built into fish: press → (or Ctrl+F) to accept.
# Tab shows completions for commands, flags, files, git branches, and more.

fish_add_path -g ~/.local/bin   # install-app, uninstall-app and your own scripts

set -gx EDITOR nvim
set -gx VISUAL nvim

if status is-interactive
    set -g fish_greeting

    # Pure prompt in dive.sh colours
    set -g pure_color_primary 9D4EDD
    set -g pure_color_success E6FF00
    set -g pure_color_mute 6B6478
    set -g pure_color_danger FF3B30
    set -g pure_enable_single_line_prompt true

    # Suggestion and syntax colours
    set -g fish_color_autosuggestion 4A4458
    set -g fish_color_command D4E57A
    set -g fish_color_param F2F0EA
    set -g fish_color_quote C9A3F0
    set -g fish_color_error FF3B30
    set -g fish_color_comment 6B6478
    set -g fish_color_operator 9D4EDD
    set -g fish_pager_color_prefix E6FF00

    # Nicer ls / cat
    alias ls 'eza --group-directories-first --icons=auto'
    alias ll 'eza -l --git --group-directories-first --icons=auto'
    alias la 'eza -la --git --group-directories-first --icons=auto'
    alias tree 'eza --tree --icons=auto'
    alias cat 'bat --paging=never --style=plain'
    alias vim nvim

    # z <part of a folder name> jumps there (learns from where you cd)
    zoxide init fish | source

    # install-app [words] / uninstall-app [words]: fuzzy package search with paru

    # fzf.fish: Ctrl+R history, Ctrl+Alt+F files, Ctrl+Alt+L git log,
    # Ctrl+Alt+V variables (moved off Ctrl+V so Ctrl+V pastes like normal)
    if functions -q fzf_configure_bindings
        fzf_configure_bindings --variables=\e\cv
    end
end
