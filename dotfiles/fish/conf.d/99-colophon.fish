# Colophon fish colors (sandbox)
set -g fish_color_normal e7e2d7
set -g fish_color_command 86b5a8
set -g fish_color_param e7e2d7
set -g fish_color_option b9b3a7
set -g fish_color_quote a3bf8b
set -g fish_color_error d48a7c
set -g fish_color_comment 858076
set -g fish_color_operator 93abd4
set -g fish_color_redirection 93abd4
set -g fish_color_end 858076
set -g fish_color_autosuggestion 4a4c55
set -g fish_color_selection --background=21252d
set -g fish_color_search_match --background=21252d
set -g fish_greeting ""

# User CLI tools must be discoverable in fresh fish sessions (opencode/bun
# live in ~/.bun/bin; fd, lazygit, zed, spicetify, yarn, ... in ~/.local/bin;
# Go binaries in ~/go/bin). fish_add_path dedupes and persists the result in
# fish_variables, so this runs cleanly on every shell start.
set -l colophon_user_paths
for dir in $HOME/.local/bin $HOME/.bun/bin $HOME/go/bin $HOME/.spicetify
    if test -d $dir
        set -a colophon_user_paths $dir
    end
end
if test -n "$colophon_user_paths"
    fish_add_path --prepend $colophon_user_paths
end
