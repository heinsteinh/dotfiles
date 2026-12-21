#!/bin/bash
# Install additional CLI tools for software development

set -euo pipefail

# Simple logging function
log_warning() {
    echo "[WARNING] $1"
}

echo "Installing CLI tools for software development..."

# Make rustup's cargo visible when this runs from a shell that hasn't loaded it yet
# shellcheck source=/dev/null
[[ -f "$HOME/.cargo/env" ]] && source "$HOME/.cargo/env"

# Detect package manager and install platform-specific tools
if command -v pacman &> /dev/null; then
    # Arch Linux
    echo "Installing tools for Arch Linux..."

    # Core development tools
    sudo pacman -S --needed --noconfirm \
        ranger \
        httpie \
        nmap \
        tldr \
        ncdu \
        tree \
        unzip \
        zip \
        curl \
        wget \
        rsync \
        git-delta \
        starship \
        zoxide \
        mcfly

    # Network and system tools
    sudo pacman -S --needed --noconfirm \
        nload \
        iotop \
        nethogs \
        duf \
        broot \
        choose \
        sd \
        tealdeer

    # Development and debugging tools
    sudo pacman -S --needed --noconfirm \
        strace \
        ltrace \
        lsof \
        socat \
        netcat \
        tcpdump \
        wireshark-cli

    # Text processing and data tools
    sudo pacman -S --needed --noconfirm \
        miller \
        pandoc \
        shellcheck \
        yamllint \
        hadolint-bin

    # AUR packages (if yay is available)
    if command -v yay &> /dev/null; then
        yay -S --noconfirm \
            thefuck \
            neofetch \
            doggo \
            glow \
            fzf-git-sh \
            git-cliff \
            just \
            silicon \
            zellij \
            helix \
            gitui \
            onefetch \
            tokei \
            watchexec \
            direnv \
            entr \
            viddy \
            xh \
            gh \
            glab
    fi

elif command -v brew &> /dev/null; then
    # macOS
    echo "Installing tools for macOS..."

    # Core development tools (avoiding duplicates from main setup)
    brew install \
        ranger \
        httpie \
        nmap \
        tldr \
        ncdu \
        tree \
        rsync \
        git-delta \
        starship \
        zoxide \
        mcfly

    # Network and system monitoring
    brew install \
        nload \
        nethogs \
        duf \
        broot \
        choose \
        sd \
        tealdeer

    # Try to install iotop-c (may not be available on newer macOS)
    if brew search iotop-c | grep -q "iotop-c"; then
        brew install iotop-c
    else
        echo "[WARNING] iotop-c is not available for this macOS version, skipping..."
    fi

    # Development and debugging tools
    brew install \
        strace \
        lsof \
        socat \
        netcat \
        tcpdump \
        wireshark

    # Text processing and data tools
    brew install \
        miller \
        pandoc \
        shellcheck \
        yamllint \
        hadolint

    # Modern development tools
    brew install \
        thefuck \
        neofetch \
        dog \
        glow \
        just \
        silicon \
        zellij \
        helix \
        gitui \
        onefetch \
        watchexec \
        direnv \
        entr \
        viddy \
        xh \
        gh \
        glab

    # Install additional casks for development
    brew install --cask \
        stats \
        tunnelblick \
        wireshark

elif command -v apt &> /dev/null; then
    # Debian/Ubuntu
    echo "Installing tools for Debian/Ubuntu..."
    sudo DEBIAN_FRONTEND=noninteractive apt update

    # Core development tools
    sudo DEBIAN_FRONTEND=noninteractive apt install -y \
        ranger \
        httpie \
        nmap \
        tldr \
        ncdu \
        tree \
        unzip \
        zip \
        curl \
        wget \
        rsync

    # Network and system tools
    sudo DEBIAN_FRONTEND=noninteractive apt install -y \
        nload \
        iotop \
        nethogs \
        duf \
        socat \
        netcat-openbsd \
        tcpdump \
        tshark

    # Development and debugging tools
    sudo DEBIAN_FRONTEND=noninteractive apt install -y \
        strace \
        ltrace \
        lsof \
        gdb \
        valgrind

    # Text processing tools
    sudo DEBIAN_FRONTEND=noninteractive apt install -y \
        pandoc \
        shellcheck \
        yamllint \
        miller

    # Libraries needed to compile some cargo tools below (e.g. openssl-sys)
    sudo DEBIAN_FRONTEND=noninteractive apt install -y \
        pkg-config \
        cmake \
        libssl-dev

    # Install modern tools from GitHub releases or snap
    if command -v snap &> /dev/null; then
        # One at a time: some snaps (e.g. starship) have no build for every architecture, e.g. arm64.
        # gh is not listed: it has no arm64 snap and the Go step below builds it on every platform.
        for snap_pkg in starship yq jq glow; do
            if ! command -v "$snap_pkg" &> /dev/null; then
                sudo snap install "$snap_pkg" || log_warning "snap install $snap_pkg failed, skipping..."
            fi
        done
        # Helix editor: the helix-term crate on crates.io is only a placeholder
        if ! command -v hx &> /dev/null; then
            sudo snap install helix --classic || log_warning "snap install helix failed, skipping..."
        fi
    fi

    # Install additional tools via apt if available
    sudo DEBIAN_FRONTEND=noninteractive apt install -y \
        neofetch \
        thefuck \
        direnv \
        entr

    # watchexec has no apt package on Ubuntu 24.04; it comes from cargo (watchexec-cli) below

    # Note: Some modern tools might need manual installation on older Ubuntu versions
    echo "Note: Some modern CLI tools may require manual installation on this system."
fi

# Install Node.js global packages (if Node.js is available)
if command -v npm &> /dev/null; then
    echo "Installing Node.js development tools..."
    # System Node (e.g. NodeSource) has a root-owned global prefix; install globals per-user instead of using sudo
    if [[ ! -w "$(npm prefix -g)/lib" ]]; then
        npm config set prefix "$HOME/.local"
    fi
    npm install -g \
        http-server \
        json-server \
        live-server \
        nodemon \
        @angular/cli \
        create-react-app \
        vue-cli \
        typescript \
        ts-node \
        eslint \
        prettier \
        webpack-cli \
        vite \
        serve \
        npm-check-updates \
        tldr \
        fkill-cli \
        gtop \
        speed-test \
        public-ip-cli \
        is-up-cli \
        fast-cli
else
    echo "Node.js not found, skipping npm packages"
fi

# Install Python packages (user-level to avoid system package conflicts)
PY_STDLIB="$(python3 -c 'import sysconfig; print(sysconfig.get_paths()["stdlib"])' 2>/dev/null || true)"
if [[ -n "$PY_STDLIB" && -f "$PY_STDLIB/EXTERNALLY-MANAGED" ]]; then
    # PEP 668 (Ubuntu 23.04+, Debian 12+): pip --user is blocked, so install CLI apps with pipx.
    # Libraries (requests, flask, django, ...) belong in per-project virtualenvs, not globally.
    echo "Installing Python development tools with pipx (system Python is externally managed)..."
    if ! command -v pipx &> /dev/null && command -v apt &> /dev/null; then
        sudo DEBIAN_FRONTEND=noninteractive apt install -y pipx
    fi
    if command -v pipx &> /dev/null; then
        for app in httpie yt-dlp speedtest-cli howdoi pipenv poetry black flake8 mypy \
                   pytest ipython alembic pre-commit bandit safety cookiecutter virtualenv tox; do
            pipx install "$app" || log_warning "pipx install $app failed, skipping..."
        done
        pipx install --include-deps jupyter || log_warning "pipx install jupyter failed, skipping..."
    else
        log_warning "pipx not available, skipping Python packages"
    fi
elif command -v pip3 &> /dev/null; then
    echo "Installing Python development tools..."
    pip3 install --user \
        httpie \
        yt-dlp \
        speedtest-cli \
        howdoi \
        pipenv \
        poetry \
        black \
        flake8 \
        mypy \
        pytest \
        jupyter \
        ipython \
        requests \
        rich \
        typer \
        click \
        pydantic \
        fastapi \
        flask \
        django \
        sqlalchemy \
        alembic \
        pre-commit \
        bandit \
        safety \
        cookiecutter \
        virtualenv \
        tox
else
    echo "Python3/pip3 not found, skipping Python packages"
fi

# Install Go packages (if Go is available)
if command -v go &> /dev/null; then
    echo "Installing Go development tools..."
    for pkg in \
        github.com/charmbracelet/glow@latest \
        github.com/isacikgoz/gitbatch/cmd/gitbatch@latest \
        github.com/mr-karan/doggo/cmd/doggo@latest \
        github.com/cli/cli/v2/cmd/gh@latest \
        gitlab.com/gitlab-org/cli/cmd/glab@latest \
        github.com/antonmedv/fx@latest \
        github.com/rs/curlie@latest \
        github.com/mikefarah/yq/v4@latest \
        github.com/charmbracelet/soft-serve/cmd/soft@latest; do
        go install "$pkg" || log_warning "go install $pkg failed, skipping..."
    done
else
    echo "Go not found, skipping Go packages"
fi

# lazydocker: `go install ...@latest` ignores its go.mod replace directives and fails to
# compile, so install the prebuilt release binary for this OS/CPU into ~/.local/bin
if ! command -v lazydocker &> /dev/null; then
    case "$(uname -s)" in Linux) ld_os=Linux ;; Darwin) ld_os=Darwin ;; *) ld_os="" ;; esac
    case "$(uname -m)" in
        x86_64|amd64) ld_arch=x86_64 ;;
        aarch64|arm64) ld_arch=arm64 ;;
        armv7*) ld_arch=armv7 ;;
        *) ld_arch="" ;;
    esac
    ld_ver="$(curl -fsSL https://api.github.com/repos/jesseduffield/lazydocker/releases/latest 2>/dev/null \
        | sed -n 's/.*"tag_name": *"v\{0,1\}\([^"]*\)".*/\1/p' | head -1)" || ld_ver=""
    if [[ -n "$ld_os" && -n "$ld_arch" && -n "$ld_ver" ]]; then
        echo "Installing lazydocker $ld_ver..."
        ld_tmp="$(mktemp -d)"
        if curl -fsSL "https://github.com/jesseduffield/lazydocker/releases/download/v${ld_ver}/lazydocker_${ld_ver}_${ld_os}_${ld_arch}.tar.gz" \
                | tar xz -C "$ld_tmp" lazydocker; then
            mkdir -p "$HOME/.local/bin"
            install -m 755 "$ld_tmp/lazydocker" "$HOME/.local/bin/lazydocker"
        else
            log_warning "lazydocker download failed, skipping..."
        fi
        rm -rf "$ld_tmp"
    else
        log_warning "lazydocker: no release found for $(uname -s)/$(uname -m), skipping..."
    fi
fi


# Install Rust/Cargo packages (if Rust is available)
if command -v cargo &> /dev/null; then
    echo "Installing Rust development tools..."
    # One crate at a time so a single failed build doesn't stop the rest
    for crate in \
        eza \
        bat \
        ripgrep \
        fd-find \
        starship \
        zoxide \
        bottom \
        procs \
        du-dust \
        tokei \
        hyperfine \
        bandwhich \
        gping \
        watchexec-cli \
        gitui \
        git-delta \
        sd \
        choose \
        broot \
        tealdeer \
        zellij \
        xh \
        just \
        onefetch \
        macchina \
        viddy; do
        # Prefer the crate's own lockfile; if that pins dependencies that no longer build with
        # current Rust, retry with freshly resolved versions
        if ! cargo install --locked "$crate" && ! cargo install "$crate"; then
            log_warning "cargo install $crate failed, skipping..."
        fi
    done
else
    echo "Rust/Cargo not found, skipping Rust packages"
fi

# Install Ruby gems (if Ruby is available)
if command -v gem &> /dev/null; then
    echo "Installing Ruby development tools..."
    gem install \
        colorls \
        lolcat \
        tmuxinator \
        bundler \
        rails \
        jekyll \
        rubocop \
        pry \
        rspec \
        minitest
else
    echo "Ruby/gem not found, skipping Ruby packages"
fi

# Install additional development databases and tools
echo "Setting up additional development tools..."

# Create useful directories
mkdir -p ~/.local/bin
mkdir -p ~/Projects/{personal,work,learning}
mkdir -p ~/Scripts
mkdir -p ~/.ssh

# Add ~/.local/bin to PATH if not already there
if ! echo "$PATH" | grep -q "$HOME/.local/bin"; then
    echo 'export PATH="$HOME/.local/bin:$PATH"' >> ~/.zshrc.local || echo 'export PATH="$HOME/.local/bin:$PATH"' >> ~/.bashrc
fi

# Install additional useful scripts
if command -v curl &> /dev/null; then
    echo "Installing additional useful scripts..."

    # Install fzf-git if not already installed
    if [ ! -f ~/.local/bin/fzf-git.sh ]; then
        curl -fsSL https://raw.githubusercontent.com/junegunn/fzf-git.sh/main/fzf-git.sh -o ~/.local/bin/fzf-git.sh
        chmod +x ~/.local/bin/fzf-git.sh
    fi

    # Install diff-so-fancy for better git diffs
    if [ ! -f ~/.local/bin/diff-so-fancy ]; then
        # Published as a release asset; the old third_party/build_fatpack path now returns 404
        if curl -fsSL https://github.com/so-fancy/diff-so-fancy/releases/latest/download/diff-so-fancy -o ~/.local/bin/diff-so-fancy; then
            chmod +x ~/.local/bin/diff-so-fancy
        else
            rm -f ~/.local/bin/diff-so-fancy
            log_warning "diff-so-fancy download failed, skipping..."
        fi
    fi
fi

echo "✅ CLI tools installation complete!"
echo ""
echo "📋 Installed categories:"
echo "  • Core development tools and utilities"
echo "  • Network and system monitoring tools"
echo "  • Text processing and data manipulation tools"
echo "  • Modern alternatives to classic CLI tools"
echo "  • Language-specific development tools (Node.js, Python, Go, Rust, Ruby)"
echo "  • Version control and Git enhancement tools"
echo "  • Container and DevOps tools"
echo "  • Performance monitoring and debugging tools"
echo ""
echo "🔄 Please restart your terminal or run 'source ~/.zshrc' to use new tools"
echo "💡 Run 'which <tool-name>' to verify installation of specific tools"
