# Zenatuz Dotfiles 🚀

Personal dotfiles for **DevOps Engineer** — macOS (primary), Linux (secondary).  
Terminal: **Ghostty** + **Starship** prompt with Kubernetes, Terraform modules.

## Quick Install (fresh machine)

```bash
bash -c "$(curl -fsSL https://raw.githubusercontent.com/zenatuz/dotfiles/main/.install.sh)"
```

This will install:
- **Homebrew** + packages from `.brewfile`
- **Ghostty** terminal (GPU-accelerated)
- **Starship** prompt with DevOps modules
- **ZSH plugins** (autosuggestions, syntax-highlighting)
- **Helm plugins** (diff, secrets, git)
- **Docker** + **Colima** (lightweight container runtime)
- Clone dotfiles with **yadm**

## Machine-Specific Configuration

Some tools set environment variables that are specific to a single machine (e.g., corporate EDR certificates, proxy settings, internal CA bundles). These **should not** be committed to the shared dotfiles repo.

The `.zshrc` automatically sources `~/.zshrc.local` (listed in `.gitignore`) — use it for anything that only belongs on one machine:

```zsh
# ~/.zshrc.local — created only on machines that need these exports
# (never committed to dotfiles repo)

# Example: corporate EDR certificates (Aikido Security, CrowdStrike, etc.)
export CURL_CA_BUNDLE="/Library/Application Support/AikidoSecurity/EndpointProtection/run/endpoint-protection-openssl-combined-ca.pem"
export NODE_EXTRA_CA_CERTS="/Library/Application Support/AikidoSecurity/EndpointProtection/run/endpoint-protection-combined-ca.pem"
export PIP_CERT="/Library/Application Support/AikidoSecurity/EndpointProtection/run/endpoint-protection-pip-combined-ca.pem"
export REQUESTS_CA_BUNDLE="/Library/Application Support/AikidoSecurity/EndpointProtection/run/endpoint-protection-pip-combined-ca.pem"
export BUNDLE_SSL_CA_CERT="/Library/Application Support/AikidoSecurity/EndpointProtection/run/endpoint-protection-ruby-combined-ca.pem"
```

Other local override files (also gitignored):
- `~/.gitconfig.local` — machine-specific git config
- `~/.vimrc.local` — machine-specific vim settings

## Git Clean/Smudge Filter: Corporate Certificate Stripping

Some corporate tools (e.g., Aikido Security EDR) inject CA bundle variables directly into `~/.zshrc` on every shell spawn. These lines **should not** be committed, and they cannot be moved to `.zshrc.local` because the tool re-adds them automatically.

The repo versions the pieces of a git clean/smudge filter:

- `.gitattributes` → maps `.zshrc` to the `aikido` filter (`.zshrc filter=aikido`)
- `.config/yadm/filters/aikido.zsh` → the clean script that removes EDR certificate lines

**Nothing here is active automatically.** Git only runs the filter on a machine where `filter.aikido.clean` and `filter.aikido.smudge` are configured. The repo does not provide that driver configuration (`.gitconfig` is intentionally not tracked, to avoid colliding with the local `~/.gitconfig`). So on a fresh clone, a non-configured filter may not run at all, and `.zshrc` can be staged with EDR lines still in it.

**Per-machine setup (required before relying on it):**

1. Make sure the script exists at `~/.config/yadm/filters/aikido.zsh` and review its contents before using it.
2. Configure the driver in your own git config (for example, in `~/.gitconfig.local`), pointing `clean` at the script and `smudge` at `cat`.
3. Test it: stage a `.zshrc` containing an EDR line and check that the staged content (`git show :.zshrc` or `yadm diff --cached`) no longer contains it.

**Always review staged content.** Before committing or pushing, check the staged version of `.zshrc` (`yadm diff --cached .zshrc`) for certificate or EDR lines. Do not assume the filter ran.

The working copy on disk is not modified by the filter. `yadm status` may therefore show `.zshrc` as modified when the working copy has EDR lines and the staged copy does not.

## OpenCode

The global OpenCode configuration is stored at `~/.config/opencode/opencode.json`,
with custom skills under `~/.config/opencode/skills/`. Machine-local secrets such as
`~/.config/opencode/service.json` are not versioned (listed in `.gitignore`).

The tracked OpenCode V2 configuration defines the `litellm` provider, the
`smart` auto-router, model limits and permissions. It reads the API key from
`~/.config/litellm/opencode.key`, which is not tracked. The optional local
instruction files `cli-routing.md` and `docs-writing.md` are also not tracked;
restore them separately if needed.

MCP servers are not part of the tracked configuration. Any local MCP settings
live in `~/.config/opencode/opencode.jsonc`, which is **not** versioned and is
**not** ignored automatically by this repository, so do not assume that it is.
Those settings are not restored by yadm; recreate them manually on each machine.
If they contain internal URLs, account names, or other internal data, keep them
outside the repository. For the MCP configuration schema, consult the official
OpenCode documentation at https://opencode.ai/docs/mcp-servers, since the schema
has changed across versions.

## Rex and VS Code

The yadm checkout restores `~/.config/rex/init.lua` and `open-in-vscode.py`.
Existing Rex configuration is included in the installer's backup. The action is
macOS-specific and requires Rex and VS Code installed in `/Applications`.
For remote access, it also expects the Rex CLI at `/opt/homebrew/bin/rex` and
the VS Code **Remote - SSH** extension. Install Rex and the extension separately.
The installer stops before updating an existing yadm checkout with staged or
unstaged changes. Commit or stash those changes before running it again.

In Rex, select a terminal and run **Open in VS Code** from the command palette,
or press **Option+Command+V**. Local terminals use the foreground process's
directory. Remote support is limited to the Rex host `docker-minipc`; its shell
must report its directory via OSC 7. SSH sessions inside local terminals are
not supported. Reload the config after checkout if Rex is already running:

```bash
rex config check
rex config reload
```

For `docker-minipc`, create the following entry in the untracked `~/.ssh/config`.
The action forwards local port `49189` to the remote SSH port through Rex; it
does not require the Mac's Tailscale app. The Rex server and remote SSH service
must be reachable, and the `docker-minipc` host must be configured in Rex.

```sshconfig
Host rex-docker-minipc
  HostName 127.0.0.1
  Port 49189
  User zenatuz
  IdentityFile ~/.ssh/id_ed25519_personal
  IdentitiesOnly yes
  HostKeyAlias 192.168.31.22
  StrictHostKeyChecking yes
```

Provide the private key separately. Verify the server's host key through a
trusted channel and add it to `~/.ssh/known_hosts` under the `HostKeyAlias`
before connecting. The installer does not create SSH configuration or trust
host keys. If port `49189` is already used by another process, the action fails.
The forward belongs to the Rex session used to create it; closing that session
can disconnect VS Code. Other remote hosts are not configured by this action.

## Rex Server (Linux)

Rex is installed from the official package repository and runs as a personal
server (`rex server install`). Tracked configuration:

- `~/.config/systemd/user/rex.service.d/tailscale.conf` - drop-in that runs
  `rex server run --tailscale`.
- `~/.config/xdg-terminals.list` - sets Rex Rune (`dev.shuv.rex-rune.desktop`)
  as the default terminal through `xdg-terminal-exec`.

Enable the personal server socket at boot with `systemctl --user enable --now rex.socket`.

OpenCode keeps its secrets in `~/.config/opencode/service.json`, which is
machine-local and must not be committed.

## SwiftBar Plugins

SwiftBar plugins are stored in `~/.swiftbar`:

- `check-network.3s.sh` — monitors gateway, internet, and DNS connectivity

For the DeepSeek plugin, create a local environment file:

```bash
cp ~/.swiftbar/.env.example ~/.swiftbar/.env
# Edit ~/.swiftbar/.env and set DEEPSEEK_API_KEY
```

`.env`, `.env.*`, and local credential files must never be committed. Commit
only sanitized templates such as `.env.example`.

## Token Optimization (rtk)

[rtk](bin/rtk) (Reduced Token Kit) wraps common commands so their output uses
less LLM context. It strips ANSI escapes, truncates output to 500 lines
(`RTK_MAX_LINES`), limits lines to 2000 characters (`RTK_MAX_LINE_LEN`), and
collapses consecutive blank lines (`RTK_SQUASH_BLANKS`).

- `bin/rtk` — the wrapper script, on `PATH` via `~/bin`.
- `.config/token-optimization/rtk.aliases.zsh` — aliases loaded by `.zshrc`:
  `ls`, `find`, `git` (`gs`, `gl`, `gd`, `ga`, `gc`, `gp`, `gpl`), `grep`,
  `pytest`, `jest`, `cargo-*`, `docker-ps`, `docker-logs`, `kubectl-pods`,
  `kubectl-logs`.
- Prefix a command with `\` to bypass rtk (e.g. `\ls`, `\git status`).
- Only active in interactive zsh sessions; `cat` uses `bat` and `rg` is plain
  ripgrep (not wrapped by rtk).

## Local LiteLLM Proxy (machine-specific)

A local [LiteLLM](https://docs.litellm.ai/) proxy routes OpenCode to the GitHub
Copilot subscription. It is **per-machine**: the service definition, config and
master key are never committed. Only the pieces that are safe and portable are
tracked:

| Piece | Where | Tracked |
|-------|-------|---------|
| OpenCode provider (`litellm`) | `~/.config/opencode/opencode.json` | yes, key read from a file |
| Proxy config (models, router) | `~/.config/litellm/config.yaml` | no |
| Master key | `~/.config/litellm/master_key` (`chmod 600`) | no |
| OpenCode API key | `~/.config/litellm/opencode.key` (`chmod 600`) | no |
| LaunchAgent | `~/Library/LaunchAgents/dev.local.litellm.plist` | no |
| `restart_litellm` helper | `~/.zsh/zsh-custom.local` | no |

### Install

```bash
brew install postgresql@17 && brew services start postgresql@17
createdb litellm
uv tool install 'litellm[proxy]'          # binary lands in ~/.local/bin/litellm
```

Upgrade with `uv tool upgrade litellm`. Check with `litellm --version`.

Create the master key and the LaunchAgent (label `dev.local.litellm`):

```bash
mkdir -p ~/.config/litellm ~/.local/state/litellm
umask 077 && printf '%s' "$(openssl rand -hex 24)" > ~/.config/litellm/master_key
```

The plist runs `~/.local/bin/litellm --config ~/.config/litellm/config.yaml
--host 127.0.0.1 --port 4000 --num_workers 1`, with `KeepAlive` on failure and
logs in `~/.local/state/litellm/{out,err}.log`. It needs `LITELLM_MASTER_KEY`
(same value as the key file), `DATABASE_URL` pointing at the `litellm` database,
and `SSL_CERT_FILE` if the machine uses a corporate CA (launchd does **not**
read `~/.zshrc.local`).

Provision a key accepted by the proxy in `~/.config/litellm/opencode.key`
separately and restrict access to that file. OpenCode reads it through:

```json
"apiKey": "{file:~/.config/litellm/opencode.key}"
```

### `restart_litellm`

```bash
restart_litellm
```

1. **Stop LiteLLM** (`launchctl bootout`) and wait for port `4000` to free up.
2. **Restart PostgreSQL** (`brew services restart postgresql@17`) and wait for
   `127.0.0.1:5432` to accept connections.
3. **Start LiteLLM** (`launchctl bootstrap`).
4. **Health check** `GET /health/readiness`, polling every 2s for up to 30s,
   up to 3 attempts. A healthy answer also confirms the DB connection.

```
LiteLLM restart
────────────────────────────────────────
▶ Stopping LiteLLM (dev.local.litellm)
  ✔ Stopped
▶ PostgreSQL (postgresql@17)
  ✔ Database ready on 127.0.0.1:5432
▶ Starting LiteLLM (dev.local.litellm)
  ✔ Started, waiting for the API (startup runs DB migrations)
▶ Health check (up to 3 attempts, polling every 2s for 30s each)
  ✔ Attempt 1/3: healthy after ~18s

✔ LiteLLM is up
  URL      http://127.0.0.1:4000
  Status   {"status":"healthy","db":"connected"}
  PID      5177
  Database 127.0.0.1:5432
  Took     23s
```

It returns non-zero on failure: it aborts before starting LiteLLM if the
database does not come back, and prints the tail of `err.log` if the API never
turns healthy.

**Why LiteLLM stops first:** it keeps a pool of open DB connections. Restarting
PostgreSQL while they exist makes it wait for its 60s smart-shutdown timeout and
then die uncleanly (crash recovery on the next start). Stopping LiteLLM first
cuts a full restart from ~85s to ~25s.

## Archived Git Branches

Retired work-in-progress branches can be cleared from the local branch list
without losing them. The tip is parked in a custom ref namespace
(`refs/archive/<branch-name>`) instead:

- invisible to `git branch` and `git tag`, so the branch list stays readable
- still a regular Git ref, so `git gc` will not garbage-collect the commits

```bash
# list everything archived in the current repository
git for-each-ref --format='%(refname:short)  %(objectname:short)  %(contents:subject)' refs/archive/

# inspect one without restoring it
git log --oneline refs/archive/feature/my-branch
git diff --stat main...refs/archive/feature/my-branch
git show refs/archive/feature/my-branch:path/to/file

# bring it back as a real local branch
git branch recover/my-branch refs/archive/feature/my-branch

# drop the archive entry for good (the irreversible step)
git update-ref -d refs/archive/feature/my-branch
```

To archive the branch you are on:

```bash
BRANCH=$(git branch --show-current)
git update-ref "refs/archive/$BRANCH" "$(git rev-parse HEAD)"
git branch -D "$BRANCH"
```

`-D` is required instead of `-d` when the branch was squash-merged: squash
creates a new commit on the target branch, so the original commits are not
ancestors and the safety check in `-d` refuses even though nothing would be
lost. Confirm the work is already present before archiving, for example:

```bash
git merge-tree --write-tree main <branch>
```

If the returned tree equals `git rev-parse main^{tree}`, a merge would change
nothing and the branch is safe to archive.

Archive refs are local only and are never pushed, so a fresh clone of the
repository will not contain them. Anything archived this way is only
recoverable from this machine until it is pushed as a real branch or a tag.

## What's Included

### Shell & Terminal

| Tool | What | Why |
|------|------|-----|
| [Ghostty](https://ghostty.org/) | Terminal emulator | GPU-accelerated, native macOS |
| [Starship](https://starship.rs/) | Prompt | Kubernetes, Terraform modules |
| [eza](https://eza.rocks/) | `ls` replacement | Icons, colors, tree view |
| [zoxide](https://github.com/ajeetdsouza/zoxide) | Smarter `cd` | Learn your habits, jump anywhere |
| [bat](https://github.com/sharkdp/bat) | `cat` replacement | Syntax highlighting, line numbers |
| [ripgrep](https://github.com/BurntSushi/ripgrep) | `grep` replacement | Blazing fast, recursive by default |
| [fd](https://github.com/sharkdp/fd) | `find` replacement | Fast, intuitive |
| [fzf](https://github.com/junegunn/fzf) | Fuzzy finder | Ctrl+R, Ctrl+T, fuzzy everything |
| [mcfly](https://github.com/cantino/mcfly) | Shell history | Smart suggestions with AI |
| [git-delta](https://github.com/dandavison/delta) | Git diff | Syntax-highlighted, side-by-side |
| [rtk](bin/rtk) | Reduced Token Kit | Compresses shell output for LLM context |

### Kubernetes & Cloud

| Tool | What | Why |
|------|------|-----|
| [krew](https://krew.sigs.k8s.io/) | kubectl plugin manager | Discover and install k8s plugins |
| [k9s](https://k9scli.io/) | Kubernetes TUI | Cluster management from terminal |
| [kubectx](https://github.com/ahmetb/kubectx) | Context/namespace switcher | Fast cluster hopping |
| [stern](https://github.com/stern/stern) | Multi-pod log tailing | Aggregate logs across pods |
| [popeye](https://popeyecli.io/) | Cluster sanitizer | Best practices & security checks |
| [kube-linter](https://github.com/stackrox/kube-linter) | Manifest linting | Catch misconfigs before deploy |
| [kubeconform](https://github.com/yannh/kubeconform) | Schema validation | Validate against K8s schemas |
| [nova](https://github.com/FairwindsOps/nova) | Outdated Helm charts | Detect stale charts in clusters |
| [pluto](https://github.com/FairwindsOps/pluto) | Deprecated K8s APIs | Find removed API versions |
| [kubent](https://github.com/doitintl/kube-no-trouble) | K8s API deprecations | Prevent upgrade breakage |
| [helm](https://helm.sh/) | Package manager | Deploy and manage charts |
| [trivy](https://github.com/aquasecurity/trivy) | Container/vuln scanner | Scan images, IaC, repos |
| [dive](https://github.com/wagoodman/dive) | Docker image layers | Inspect layer efficiency |
| [kind](https://kind.sigs.k8s.io/) | K8s in Docker | Local clusters for testing |

### Infrastructure as Code

| Tool | What | Why |
|------|------|-----|
| [tenv](https://github.com/tofuutils/tenv) | Terraform/OpenTofu version manager | Switch TF versions per project |
| [terraform-docs](https://terraform-docs.io/) | Auto-generate Terraform docs | Always-updated module docs |
| [terraform-ls](https://github.com/hashicorp/terraform-ls) | Terraform Language Server | Autocomplete + validation in editor |
| [checkov](https://www.checkov.io/) | IaC security scanning | Catch misconfigs in TF/K8s/YAML |

### macOS Apps (via Brew Bundle)

| App | What | Why |
|-----|------|-----|
| [Ghostty](https://ghostty.org/) | GPU-accelerated terminal emulator | Blazing fast, native macOS feel |
| [Colima](https://github.com/abiosoft/colima) | Lightweight container runtime | Docker Desktop alternative, no license needed |
| [Raycast](https://raycast.com/) | Spotlight replacement | Quick launcher + extensions |
| [Rectangle](https://rectangleapp.com/) | Window management | Snap windows with keyboard |
| [AltTab](https://alt-tab-macos.netlify.app/) | Windows-style window switcher | Alt+Tab with app previews |
| [Stats](https://github.com/exelban/Stats) | System monitor menu bar | CPU, RAM, disk, network at a glance |
| [1Password](https://1password.com/) | Password manager | Secrets, SSH keys, tokens |
| [Thaw](https://github.com/matthewlawson/thaw) | Menu bar manager | Organize menu bar icons (Ice alternative) |
| [MonitorControl](https://github.com/MonitorControl/MonitorControl) | External monitor controls | Brightness/volume for non-Apple displays |
| [Amphetamine](https://apps.apple.com/app/id937984704) | Keep Mac awake | Prevent sleep during long runs |
| [Microsoft Remote Desktop](https://apps.microsoft.com/detail/9WZDNCRFJ3PS) | RDP client | Remote desktop to Windows VMs |

> Full cask and Mac App Store list in [.brewfile](.brewfile) (browserosaurus, meetingbar, deepl, shottr, vipinator, Unsplash Wallpapers, and more).

### Container Runtime

On macOS, container runtime is split into two layers:

| Layer | Project | Role |
|-------|---------|------|
| **Daemon** | [Colima](https://github.com/abiosoft/colima) | Runs the Docker engine inside a lightweight Lima VM — no Docker Desktop license needed |
| **CLI** | [Docker CLI](https://github.com/docker/cli) / [Compose](https://github.com/docker/compose) | Client tools that connect to Colima's socket (`colima` manages the `docker` context automatically) |

On Linux, the Docker daemon runs natively and both packages serve their standard roles.

#### Colima Automation

To avoid wasting 8 GB of RAM when no containers are running, two automations are in place:

**Auto-start** (in `.zshrc`): a shell function wraps the `docker` command. If Colima is stopped, it starts the VM automatically before running the docker command. Use `command docker` to bypass.

**Auto-stop** (`~/.config/colima/autostop.sh` + LaunchAgent): runs every 5 minutes via a macOS LaunchAgent. If no containers are running for 3 consecutive checks (~15 min), Colima is stopped. The plist uses `$HOME` expansion (via `bash -c`) so it's portable across machines.

```bash
# First-time setup (on a new Mac):
ln -s ~/.config/colima/com.user.colima-autostop.plist ~/Library/LaunchAgents/
launchctl bootstrap gui/$(id -u) ~/Library/LaunchAgents/com.user.colima-autostop.plist

# Manual control
launchctl bootout gui/$(id -u)/com.user.colima-autostop   # disable auto-stop
launchctl bootstrap gui/$(id -u) ~/Library/LaunchAgents/com.user.colima-autostop.plist  # re-enable

# View auto-stop logs
cat ~/.local/state/colima/autostop.log

# Adjust idle timeout: edit INTERVAL_SEC and MAX_IDLE_SEC in ~/.config/colima/autostop.sh
```

## Starship Prompt

The prompt is optimized for DevOps workflows with modules shown on demand:

- **Left side**: username, hostname, directory, git, terraform, docker context, command duration, exit status
- **Right side**: Kubernetes context (`󰥋`), battery, time
- **Transient prompt**: full prompt replaced by `❯` after pressing Enter (cleaner output)
- **Notifications**: long-running commands (>30s) notify when terminal is unfocused

## Manual Setup

### After first install

```bash
# Once everything is installed, restart your terminal
# or source the config
source ~/.zshrc

# Set your git identity (create ~/.gitconfig.local)
git config --file ~/.gitconfig.local user.name "Your Name"
git config --file ~/.gitconfig.local user.email "your@email.com"
```

### Machine-specific overrides

Create `~/.zshrc.local` for machine-specific settings (not tracked by yadm):

```bash
#!/bin/zsh

# Example: project-specific paths
export PATH="$HOME/projects/my-tools:$PATH"

# Example: work-specific aliases
alias kprod="kubectx prod-cluster"
```

### Rex hosts

Rex keeps its host list on the home server (the `maquina` host), not in a client
file. Clients read the live list by pointing `REX_HOME` at the Tailscale-backed
Rex endpoint:

```bash
export REX_HOME=https://maquina.tail313b2e.ts.net
rex hosts list
```

`.zshrc` sets this automatically on every machine except `maquina`, which keeps
using its local socket. An existing `REX_HOME` value is left untouched, and
`~/.zshrc.local` is sourced last so you can override it per machine. As an
alternative to the environment variable, run `rex home set <endpoint>` once to
persist the choice in the Rex client config.

The committed snapshot at `.config/rex/hosts.json` is a reference/backup only.
Rex has no `hosts import` command, so restoring that file does not repopulate a
client — it is there to document what the live directory looked like. Refresh it
from the home server when you want a current copy:

```bash
ssh -o BatchMode=yes 192.168.31.10 'rex hosts list --json' > .config/rex/hosts.json
```

A new machine needs three things: these dotfiles (installed via the script or
`yadm clone`), a running Tailscale client on the same tailnet, and `REX_HOME`
(pointed at the endpoint by `.zshrc`, or set with `rex home set`). Once those are
in place, `rex hosts list` shows the same live list everywhere.

### Font

Install **MesloLGS NF** (already in Brewfile for macOS):

```bash
brew install --cask font-meslo-lg-nerd-font
```

Configure your terminal → Font face: `MesloLGS NF`

### Updating Packages

```bash
# Update brew and all packages
brew update && brew upgrade && brew cleanup

# Or use the alias
update
```

### Regenerate Brewfile

```bash
brew bundle dump --file=.brewfile --force
```

### Just the dotfiles (without setup script)

If you only want the configs without the installer:

```bash
cd ~
yadm clone https://github.com/zenatuz/dotfiles.git
# or if you already have yadm set up:
yadm pull
```

## Structure

```
.
├── .brewfile          # Homebrew packages (macOS + Linux)
├── .config/
│   ├── ghostty/
│   │   └── config     # Ghostty terminal config (theme, font, opacity)
│   ├── nvim/
│   │   └── init.vim   # Neovim config (sources .vimrc)
│   ├── opencode/
│   │   ├── opencode.json # OpenCode configuration
│   │   └── skills/       # OpenCode skills
│   ├── systemd/user/
│   │   └── rex.service.d/tailscale.conf
│   ├── token-optimization/
│   │   └── rtk.aliases.zsh # rtk shell aliases
│   ├── rex/
│   │   └── hosts.json # Rex host-list snapshot (reference/backup only)
│   └── starship.toml     # Starship prompt with k8s/terraform
├── bin/
│   └── rtk            # Reduced Token Kit wrapper
├── .editorconfig      # Editor settings
├── .gitconfig         # Git configuration (with delta, aliases)
├── .gitignore         # Git ignore rules
├── .helmlist          # Helm plugins
├── .install.sh        # One-shot setup script
├── LICENSE            # MIT License
├── .swiftbar/
│   ├── .env.example    # Sanitized credential template
│   └── *.sh             # SwiftBar plugins
├── .vimrc             # Vim/Neovim config (line numbers, syntax, indentation)
├── .zshrc             # Zsh configuration
├── .zsh/
│   └── zsh-custom.sh  # Aliases & functions
```

Not tracked (machine-specific): `~/.ssh/config`, `~/.zshrc.local`, `~/.zsh/zsh-custom.local`,
`~/.gitconfig.local`, `~/.config/litellm/`, `~/.config/opencode/opencode.jsonc`, and
`~/Library/LaunchAgents/dev.local.litellm.plist`.
