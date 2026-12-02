#!/usr/bin/env bash
#
# Human macOS install script
# Provisions a fresh macOS machine with dotfiles, packages, and repos
#
# Usage: make install-macos
#

set -euo pipefail

readonly DOTF="${DOTF:-$HOME/dotf}"
readonly REPO_DIR="${REPO_DIR:-$HOME/repos}"

# --- Logging ---
log_info()  { printf '➡️  %s\n' "$*"; }
log_ok()    { printf '✅ %s\n' "$*"; }
log_warn()  { printf '⚠️  %s\n' "$*" >&2; }

# --- Homebrew ---
install_homebrew() {
    if command -v brew &>/dev/null; then
        log_ok "Homebrew already installed"
        return
    fi

    log_info "Installing Homebrew..."
    /bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"
    eval "$(/opt/homebrew/bin/brew shellenv)"
    log_ok "Homebrew installed"
}

# --- Packages ---
install_packages() {
    log_info "Installing packages..."

    local packages=(
        # Core
        git
        neovim
        tmux
        fzf
        eza
        ripgrep

        # Zsh
        zsh
        zsh-autosuggestions
        zsh-syntax-highlighting
        powerlevel10k

        # Languages (LSPs handled by Mason)
        go
        golangci-lint
        node

        # Tools
        tree-sitter
        gh
        imagemagick
        protobuf
    )

    brew update
    brew install "${packages[@]}"
    if ! command -v agy &>/dev/null; then
        brew install --cask antigravity-cli
    fi

    log_ok "Packages installed"
}

# --- Markdown preview tools ---
install_markdown_preview_tools() {
    log_info "Installing Markdown preview tools..."

    if command -v mmdc &>/dev/null; then
        log_ok "Mermaid CLI already installed"
        return
    fi

    npm install -g @mermaid-js/mermaid-cli
    log_ok "Markdown preview tools installed"
}

# --- Directories ---
create_directories() {
    log_info "Creating directories..."

    mkdir -p ~/.config
    mkdir -p ~/.cache/zsh
    mkdir -p ~/.claude
    mkdir -p ~/.agents
    mkdir -p ~/.codex/skills
    mkdir -p ~/.codex/agents
    mkdir -p ~/.eskills   # external (untracked) skills, merged in by agent-skills-sync
    mkdir -p ~/.eagents   # external (untracked) subagents, merged in by agent-skills-sync
    mkdir -p ~/.local/bin
    mkdir -p "$REPO_DIR"

    log_ok "Directories created"
}

# --- Symlinks ---
create_symlinks() {
    log_info "Creating symlinks..."

    ln -sf "$DOTF/zsh/zshrc" ~/.zshrc
    ln -sf "$DOTF/nvim" ~/.config/nvim
    ln -sf "$DOTF/tmux" ~/.config/tmux
    ln -sf "$DOTF/config/ghostty" ~/.config/ghostty

    # Skills + subagents (canonical + external) are linked per-item, including
    # ~/.claude/agents, by agent-skills-sync.
    bash "$DOTF/bin/local/bin/agent-skills-sync"

    log_ok "Symlinks created"
}

# --- Git ---
configure_git() {
    log_info "Configuring git..."

    local excludes_file
    excludes_file=$(git config --global --get core.excludesFile || true)
    if [[ -z "$excludes_file" ]]; then
        excludes_file="$HOME/.gitignore_global"
        git config --global core.excludesFile "$excludes_file"
    elif [[ "$excludes_file" == "~/"* ]]; then
        excludes_file="$HOME/${excludes_file#~/}"
    fi

    touch "$excludes_file"
    if ! grep -qxF ".agents/" "$excludes_file" && ! grep -qxF ".agents" "$excludes_file"; then
        printf '.agents/\n' >> "$excludes_file"
    fi

    log_ok "Git configured"
}

# --- Repos ---
clone_repos() {
    log_info "Cloning repos..."

    local repos=(
        "git@github.com:sashajdn/gogorithms.git"
        "git@github.com:sashajdn/rustgorithms.git"
        "git@github.com:sashajdn/roml.git"
        "git@github.com:sashajdn/pygos.git"
        "git@github.com:sashajdn/orderbook.git"
        "git@github.com:sashajdn/intervention.git"
        "git@github.com:sashajdn/sushidog.git"
    )

    for repo in "${repos[@]}"; do
        local name
        name=$(basename "$repo" .git)
        local dest="$REPO_DIR/$name"

        if [[ -d "$dest" ]]; then
            log_warn "$name already exists, skipping"
            continue
        fi

        git clone "$repo" "$dest" || log_warn "Failed to clone $name"
    done

    log_ok "Repos cloned"
}

# --- Wiki ---
setup_wiki() {
    local wiki_dir="$HOME/wiki"

    if [[ ! -d "$wiki_dir" ]]; then
        log_info "Cloning wiki..."
        git clone git@github.com:sashajdn/wiki.git "$wiki_dir" || { log_warn "Failed to clone wiki"; return; }
    fi

    log_info "Installing wiki..."
    (cd "$wiki_dir" && ./install.sh)
    log_ok "Wiki setup complete"
}

# --- NVM ---
install_nvm() {
    if [[ -d "$HOME/.nvm" ]]; then
        log_ok "NVM already installed"
        return
    fi

    log_info "Installing NVM..."
    local latest
    latest=$(curl -s https://api.github.com/repos/nvm-sh/nvm/releases/latest | grep '"tag_name"' | cut -d'"' -f4)
    curl -o- "https://raw.githubusercontent.com/nvm-sh/nvm/${latest}/install.sh" | bash
    log_ok "NVM installed"
}

# --- Python ---
install_python() {
    log_info "Installing Python and Poetry..."
    "$DOTF/install/macos/python.sh"
    log_ok "Python setup complete"
}

# --- Sanki ---
install_sanki() {
    if command -v sanki &>/dev/null; then
        log_ok "Sanki already installed"
        return
    fi

    log_info "Installing Sanki..."

    local sanki_dir="$REPO_DIR/sanki"
    if [[ ! -d "$sanki_dir" ]]; then
        git clone https://github.com/sashajdn/sanki.git "$sanki_dir"
    fi

    (cd "$sanki_dir" && make install)
    log_ok "Sanki installed"
}

# --- Main ---
main() {
    log_info "Human macOS setup starting..."

    install_homebrew
    install_packages
    install_markdown_preview_tools
    create_directories
    create_symlinks
    configure_git
    clone_repos
    setup_wiki
    install_nvm
    install_python
    install_sanki

    log_ok "Done! Start a new shell or run: exec zsh"
}

main "$@"
