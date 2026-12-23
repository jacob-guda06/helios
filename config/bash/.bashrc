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

# ---------- Welcome ----------
# Show system information in each new terminal, without the logo if the
# window is too narrow for both.
if (( $(tput cols) < 96 )); then
    fastfetch --logo none
else
    fastfetch
fi
