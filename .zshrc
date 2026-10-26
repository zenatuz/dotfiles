# ═══════════════════════════════════════════════════════════════════
# Zsh Configuration — Starship Prompt
# ═══════════════════════════════════════════════════════════════════

# ─── Completions ─────────────────────────────────────────────────
autoload -Uz compinit
compinit

autoload bashcompinit
bashcompinit

# ─── Azure CLI Completion ────────────────────────────────────────
test -f /opt/homebrew/share/zsh/site-functions/_az && source /opt/homebrew/share/zsh/site-functions/_az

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
export ZSH_AUTOSUGGEST_HIGHLIGHT_STYLE="fg=#475569"
test -f ~/.zsh/plugins/zsh-autosuggestions/zsh-autosuggestions.zsh \
  && source ~/.zsh/plugins/zsh-autosuggestions/zsh-autosuggestions.zsh
test -f ~/.zsh/plugins/zsh-syntax-highlighting/zsh-syntax-highlighting.zsh \
  && source ~/.zsh/plugins/zsh-syntax-highlighting/zsh-syntax-highlighting.zsh

# ─── fzf (key bindings + completions) ─────────────────────────────
[ -f ~/.fzf.zsh ] && source ~/.fzf.zsh
export FZF_DEFAULT_OPTS='--color=fg:#111827,bg:#f5f7fb,hl:#1d4ed8,fg+:#111827,bg+:#dbeafe,hl+:#1d4ed8,info:#374151,prompt:#111827,pointer:#111827,marker:#111827,spinner:#111827,header:#475569'

# ─── History ──────────────────────────────────────────────────────
SAVEHIST=10000
HISTFILE="$HOME/.zsh_history"
mkdir -p "$HOME"
touch "$HISTFILE"
chmod 600 "$HISTFILE"

# ─── Aliases & Functions ─────────────────────────────────────────
# opencode e pi rodam DIRETO, resolvidos do PATH (nvm).
#
# Antes havia `alias opencode="$HOME/bin/ run opencode"`, que
# embrulhava toda sessão em : a memória capturava sempre e, com
# o MCP ligado, o schema de 25 tools (~15k tokens) entrava em todo
# request. Custo fixo que não compensa na maioria dos projetos.
#
# Para usar COM memória — só faz sentido nos projetos onde ela importa,
# e lá o opencode.json do projeto liga o MCP de volta:
#
#     opencode-mem        em vez de        opencode
#     pi-mem              em vez de        pi
#
# Reverter: ~/.zshrc.bak-<data>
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
# Keep ~/bin first so personal wrappers win over system tools.
export PATH="$HOME/bin:$PATH"

# ─── Azure DevOps PAT env loader ──────────────────────────────────
# Load local secrets only if the file exists. This keeps shell startup safe
# when a workstation does not have a PAT configured yet.
if [[ -f "$HOME/.ado.env" ]]; then
  set -a
  source "$HOME/.ado.env"
  set +a
fi

# ─── Brew (macOS ARM / Linux) ────────────────────────────────────
test -d /opt/homebrew && eval "$(/opt/homebrew/bin/brew shellenv)"
test -d ~/.linuxbrew && eval "$(~/.linuxbrew/bin/brew shellenv)"
test -d /home/linuxbrew/.linuxbrew && eval "$(/home/linuxbrew/.linuxbrew/bin/brew shellenv)"

# ─── Krew (kubectl plugins) ─────────────────────────────────────
test -d ${HOME}/.krew/bin && export PATH="${PATH}:${HOME}/.krew/bin"

# ─── Mcfly (shell history) ───────────────────────────────────────
if command -v mcfly &> /dev/null; then
  export MCFLY_LIGHT=TRUE
  eval "$(mcfly init zsh)"
fi

# ─── Zoxide (smarter cd) ─────────────────────────────────────────
if command -v zoxide &> /dev/null; then
  eval "$(zoxide init zsh)"
fi
# ─── Local overrides (machine-specific, not tracked) ────────────
# aikido-endpoint-cert-config-start
[[ -f ~/.zshrc.local ]] && source ~/.zshrc.local
# aikido-endpoint-curl-cert-config-end

# ─── Token Optimization (rtk, caveman) ─────────────────────────────

# rtk — shell command aliases (compresses shell output for LLM context)
test -d "$HOME/.config/token-optimization" && source "$HOME/.config/token-optimization/rtk.aliases.zsh"
# ─── End Token Optimization ─────────────────────────────────────

### MANAGED BY RANCHER DESKTOP START (DO NOT EDIT)
export PATH="$HOME/.rd/bin:$PATH"
### MANAGED BY RANCHER DESKTOP END (DO NOT EDIT)
export NVM_DIR="$HOME/.nvm"
[ -s "/opt/homebrew/opt/nvm/nvm.sh" ] && \. "/opt/homebrew/opt/nvm/nvm.sh"
# Keep the Node version stable for global tools like `opencode`
if command -v nvm >/dev/null 2>&1; then
  nvm alias default 24 >/dev/null 2>&1 || true
  nvm use 24 >/dev/null 2>&1 || { nvm install 24 >/dev/null 2>&1 && nvm use 24 >/dev/null 2>&1; }
fi
# Added by Antigravity CLI installer
export PATH="$HOME/.local/bin:$PATH"
# aikido-endpoint-pip-cert-config-start
# Allow Python package managers to trust the SafeChain MITM CA while preserving user-provided roots.
export PIP_CERT="/Library/Application Support/AikidoSecurity/EndpointProtection/run/endpoint-protection-pip-combined-ca.pem"
export REQUESTS_CA_BUNDLE="/Library/Application Support/AikidoSecurity/EndpointProtection/run/endpoint-protection-pip-combined-ca.pem"
export POETRY_CERTIFICATES_PYPI_CERT="/Library/Application Support/AikidoSecurity/EndpointProtection/run/endpoint-protection-pip-combined-ca.pem"
export UV_SYSTEM_CERTS=true
# aikido-endpoint-pip-cert-config-end
# aikido-endpoint-ruby-cert-config-start
# Allow Ruby Bundler to trust the SafeChain MITM CA while preserving public roots.
export BUNDLE_SSL_CA_CERT="/Library/Application Support/AikidoSecurity/EndpointProtection/run/endpoint-protection-ruby-combined-ca.pem"
# aikido-endpoint-ruby-cert-config-end
# aikido-endpoint-curl-cert-config-v2-start
# Allow curl and other OpenSSL-linked tools to trust the SafeChain MITM CA while preserving the system roots.
export SSL_CERT_FILE="/Library/Application Support/AikidoSecurity/EndpointProtection/run/endpoint-protection-openssl-combined-ca.pem"
export CURL_CA_BUNDLE="/Library/Application Support/AikidoSecurity/EndpointProtection/run/endpoint-protection-openssl-combined-ca.pem"
# aikido-endpoint-curl-cert-config-v2-end
