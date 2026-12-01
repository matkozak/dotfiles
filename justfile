set shell := ["sh", "-euc"]

packages := replace(trim('''
    claude
    editorconfig
    ghostty
    git
    mise
    nvim
    R
    rex
    tmux
    zed
    zsh
'''), "\n", " ")

xdg_cache_home := env("XDG_CACHE_HOME", home_directory() / ".cache")
xdg_data_home  := env("XDG_DATA_HOME", home_directory() / ".local/share")
xdg_state_home := env("XDG_STATE_HOME", home_directory() / ".local/state")
zcomp_dir      := xdg_data_home / "zsh/completions"

# list available recipes
default:
    @just --list

# create required directories
[private]
@dirs:
    mkdir -p "{{ xdg_cache_home }}/zsh"
    mkdir -p "{{ xdg_state_home }}/zsh"
    mkdir -p "{{ zcomp_dir }}"

# install Brewfile packages
[macos, group('macos')]
brew:
    brew bundle --file=macos/Brewfile

# symlink dotfile packages
stow: dirs
    stow -v --no-folding {{ packages }}

# re-stow (repair symlinks)
restow: dirs
    stow -v --no-folding -R {{ packages }}

# remove symlinks
unstow:
    stow -v -D {{ packages }}

# install mise-managed tools (needs the stowed config)
mise:
    mise install

# generate shell completions
completions: dirs
    #!/bin/sh
    set -eu
    gen() {
        # name tool command
        # command can be multiple words
        name="$1"; shift
        tool="$1"; shift
        if command -v "$tool" >/dev/null 2>&1; then
            "$@" > "{{ zcomp_dir }}/_$name"
            echo "  generated _$name"
        else
            echo "  skipping _$name ($tool not found)"
        fi
    }
    echo "Generating zsh completions..."
    gen cargo   rustup  rustup completions zsh cargo
    gen gh      gh      gh completion -s zsh
    gen mise    mise    mise completion zsh
    gen rustup  rustup  rustup completions zsh
    gen uv      uv      uv generate-shell-completion zsh
    gen uvx     uvx     uvx --generate-shell-completion zsh
    # drop the compinit cache so the next shell picks up new completions
    rm -f "{{ xdg_cache_home }}/zsh"/zcompdump-*
    echo "Done."

# enable SSH access
[macos, group('macos')]
ssh:
    sudo systemsetup -setremotelogin on
    @echo ""
    @echo "  === Manual: disable password auth ==="
    @echo "      sudo vi /etc/ssh/sshd_config"
    @echo "      Set: PasswordAuthentication no"
    @echo "      Then: sudo launchctl kickstart -k system/com.openssh.sshd"
    @echo ""
    @echo "  === Manual: add your public key ==="
    @echo "      mkdir -p ~/.ssh && cat your_key.pub >> ~/.ssh/authorized_keys"
    @echo "      chmod 700 ~/.ssh && chmod 600 ~/.ssh/authorized_keys"

# set the machine name everywhere (pins $HOST across networks)
[macos, group('macos')]
hostname name:
    sudo scutil --set ComputerName "{{ name }}"
    sudo scutil --set LocalHostName "{{ name }}"
    sudo scutil --set HostName "{{ name }}"

# apply macOS preferences
[macos, group('macos')]
macos:
    sh macos/defaults.sh

# full bootstrap: brew + stow + mise tools + completions + macOS preferences
[macos, group('macos')]
bootstrap: brew stow mise
    # mise tools aren't on PATH until the next login shell
    mise exec -- just completions
    just macos

# full bootstrap: stow + mise tools + completions
[linux]
bootstrap: stow mise
    # mise tools aren't on PATH until the next login shell
    mise exec -- just completions
