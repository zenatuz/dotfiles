# ═══════════════════════════════════════════════════════════════════
# Zsh Configuration — Starship Prompt
# ═══════════════════════════════════════════════════════════════════

# ─── Completions ─────────────────────────────────────────────────
autoload -Uz compinit
compinit

autoload bashcompinit
bashcompinit

# ─── kubectl Completion ──────────────────────────────────────────
if command -v kubectl &> /dev/null; then
  source <(kubectl completion zsh)
fi

# ─── Starship Prompt ──────────────────────────────────────────────
eval "$(starship init zsh)"

# Blank line between commands (skip on first prompt)
typeset -i _first_prompt=1
_preexec_hook() { _first_prompt=0 }
_precmd_hook() {
  if (( _first_prompt == 0 )); then
    print ""
  fi
}
preexec_functions+=(_preexec_hook)
precmd_functions+=(_precmd_hook)

# ─── Suppress PROMPT_SP (the stray % on partial lines) ────────────
unsetopt PROMPT_SP

# ─── Transient Prompt (replace with ❯ after Enter) ────────────────
# function _starship_transient_prompt() {
#   print -n '\r\e[K'
#   print -Pn '%B%F{green}❯%f%b '
# }
# autoload -Uz add-zsh-hook
# add-zsh-hook preexec _starship_transient_prompt

# ─── Window Title (show current dir) ──────────────────────────────
function set_win_title() { echo -ne "\033]0; ${PWD/#$HOME/~} \007" }
precmd_functions+=(set_win_title)

# ─── ZSH Plugins ─────────────────────────────────────────────────
export ZSH_AUTOSUGGEST_HIGHLIGHT_STYLE="fg=#ffff87"
test -f ~/.zsh/plugins/zsh-autosuggestions/zsh-autosuggestions.zsh \
  && source ~/.zsh/plugins/zsh-autosuggestions/zsh-autosuggestions.zsh
test -f ~/.zsh/plugins/zsh-syntax-highlighting/zsh-syntax-highlighting.zsh \
  && source ~/.zsh/plugins/zsh-syntax-highlighting/zsh-syntax-highlighting.zsh

# ─── fzf (key bindings + completions) ─────────────────────────────
if [ -f ~/.fzf.zsh ]; then
  source ~/.fzf.zsh
elif command -v fzf >/dev/null 2>&1; then
  source <(fzf --zsh)
fi

# ─── History ──────────────────────────────────────────────────────
SAVEHIST=10000
HISTFILE=~/.zsh_history

# ─── Aliases & Functions ─────────────────────────────────────────
test -f ~/.zsh/zsh-custom.sh && source ~/.zsh/zsh-custom.sh

# ─── SSH Agent ───────────────────────────────────────────────────
# macOS handles ssh-agent via keychain automatically.
# This only starts it for Linux/WSL where it's not managed.
if [[ "$OSTYPE" != "darwin"* ]] && [ -z "$SSH_AUTH_SOCK" ]; then
  ssh-agent -s &> $HOME/.ssh/ssh-agent
  eval "$(cat $HOME/.ssh/ssh-agent)" > /dev/null
fi

# ─── Key Bindings ────────────────────────────────────────────────
bindkey "^[[H" beginning-of-line
bindkey "^[[F" end-of-line

# ─── PATH ────────────────────────────────────────────────────────
export PATH="$HOME/.local/bin:$HOME/.opencode/bin:$PATH"
export PATH="$PATH:$HOME/bin"

# ─── Docker default platform (linux/amd64 on Apple Silicon) ──────
export DOCKER_DEFAULT_PLATFORM=linux/amd64

# ─── Brew (macOS ARM / Linux) ────────────────────────────────────
test -d /opt/homebrew && eval "$(/opt/homebrew/bin/brew shellenv)"
test -d ~/.linuxbrew && eval "$(~/.linuxbrew/bin/brew shellenv)"
test -d /home/linuxbrew/.linuxbrew && eval "$(/home/linuxbrew/.linuxbrew/bin/brew shellenv)"

# ─── Krew (kubectl plugins) ─────────────────────────────────────
test -d ${HOME}/.krew/bin && export PATH="${PATH}:${HOME}/.krew/bin"

# ─── Mcfly (shell history) ───────────────────────────────────────
if command -v mcfly &> /dev/null; then
  eval "$(mcfly init zsh)"
fi

# ─── Zoxide (smarter cd) ─────────────────────────────────────────
if command -v zoxide &> /dev/null; then
  eval "$(zoxide init zsh)"
fi

# ─── MySQL Client ────────────────────────────────────────────────
test -d /opt/homebrew/opt/mysql-client/ \
  && export PATH="/opt/homebrew/opt/mysql-client/bin:$PATH"

# ─── Colima auto-start (macOS only) ──────────────────────────────
# On Linux the Docker daemon runs natively, so don't route docker through Colima.
if [[ "$OSTYPE" == "darwin"* ]]; then
  docker() {
    if [ -S "$HOME/.colima/default/docker.sock" ]; then
      command docker "$@"
    else
      echo "Starting Colima..." >&2
      colima start || return 1
      command docker "$@"
    fi
  }
fi
# ─── End Colima auto-start ─────────────────────────────────────

# ─── Rex host directory ─────────────────────────────────────────
# Clients read the live host list from the Tailscale-backed Rex home.
# The home server (maquina) keeps using its local socket.
[[ "$(hostname)" != "maquina" ]] && export REX_HOME="${REX_HOME:-https://maquina.tail313b2e.ts.net}"

# ─── Local overrides (machine-specific, not tracked) ────────────


# ─── Token Optimization (rtk, caveman) ─────────────────────────────

# rtk — shell command aliases (compresses shell output for LLM context)
test -d "$HOME/.config/token-optimization" && source "$HOME/.config/token-optimization/rtk.aliases.zsh"
# ─── End Token Optimization ─────────────────────────────────────

# ─── Machine-local overrides (not tracked) ───────────────────────
test -f ~/.zshrc.local && source ~/.zshrc.local
