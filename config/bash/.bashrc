# Helios Bash configuration.
# Loaded by every interactive shell.

# Stop here for non-interactive shells, such as scripts.
[[ $- != *i* ]] && return

# ---------- Environment ----------
# Programs installed for this user only, such as Zed and Claude Code.
export PATH="$HOME/.local/bin:$PATH"

# ---------- Aliases ----------
alias ls='ls --color=auto'
alias grep='grep --color=auto'

# ---------- Prompt ----------
# Starship draws the prompt; its settings are in ~/.config/starship.toml.
# Without it, fall back to [user@host directory]$
PS1='[\u@\h \W]\$ '
command -v starship > /dev/null && eval "$(starship init bash)"

# ---------- Navigation ----------
# Tab completion is configured in ~/.inputrc.

# Type a folder's name to open it, without cd.
shopt -s autocd

# fzf: Alt+C opens a folder, Ctrl+T inserts a file path, Ctrl+R searches
# history, and ** followed by Tab picks from a list (cd ~/**).
export FZF_DEFAULT_OPTS="--height=40% --layout=reverse --border=rounded \
--color=fg:#ebdbb2,bg:-1,hl:#E0AF68,fg+:#ebdbb2,bg+:#3c3836,hl+:#E0AF68 \
--color=border:#E0AF68,prompt:#E0AF68,pointer:#E0AF68,marker:#b8bb26 \
--color=info:#a89984,header:#a89984,spinner:#E0AF68"
# Include hidden folders such as ~/.config in the ** list, but skip clutter.
export FZF_COMPLETION_PATH_OPTS="--walker=file,dir,follow,hidden --walker-skip=.git,node_modules,.cache"
export FZF_COMPLETION_DIR_OPTS="--walker=dir,follow,hidden --walker-skip=.git,node_modules,.cache"
command -v fzf > /dev/null && eval "$(fzf --bash)"

# zoxide: "z name" jumps to a visited folder, "zi" picks one from a list.
# Keep this after the prompt, which it adds itself to.
command -v zoxide > /dev/null && eval "$(zoxide init bash)"

# ---------- Welcome ----------
# Show system information in each new terminal, without the logo if the
# window is too narrow for both.
if (( $(tput cols) < 96 )); then
    fastfetch --logo none
else
    fastfetch
fi
