#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$ROOT"

info() { printf '\033[1;34m[i]\033[0m %s\n' "$1"; }
ok()   { printf '\033[1;32m[✓]\033[0m %s\n' "$1"; }

# ---------------------------------------------------------------------------
# 1. Packages (repository + AUR)
# ---------------------------------------------------------------------------
if ! command -v yay >/dev/null 2>&1; then
    echo "[✗] yay not found. Install yay and run again." >&2
    exit 1
fi

info "Installing packages..."
yay -S --needed --noconfirm \
    --answerclean None --answerdiff None --answeredit None \
    - < .setup/packages.txt \
    || echo "[!] Some packages failed; check the log above and continue."
ok "Packages processed."

# ---------------------------------------------------------------------------
# 2. NVIDIA (only if an NVIDIA GPU is present)
# ---------------------------------------------------------------------------
info "Checking NVIDIA driver..."
bash .setup/nvidia.sh

# ---------------------------------------------------------------------------
# 3. oh-my-zsh + plugins (without touching .zshrc)
# ---------------------------------------------------------------------------
if [ ! -d "$HOME/.oh-my-zsh" ]; then
    info "Installing oh-my-zsh..."
    RUNZSH=no KEEP_ZSHRC=yes sh -c \
        "$(curl -fsSL https://raw.githubusercontent.com/ohmyzsh/ohmyzsh/master/tools/install.sh)" "" --unattended
fi

ZSH_CUSTOM="${ZSH_CUSTOM:-$HOME/.oh-my-zsh/custom}"
clone_if_missing() { [ -d "$2" ] || git clone --depth=1 "$1" "$2"; }

clone_if_missing https://github.com/zsh-users/zsh-autosuggestions "$ZSH_CUSTOM/plugins/zsh-autosuggestions"
clone_if_missing https://github.com/zsh-users/zsh-syntax-highlighting "$ZSH_CUSTOM/plugins/zsh-syntax-highlighting"
clone_if_missing https://github.com/chrissicool/zsh-256color "$ZSH_CUSTOM/plugins/zsh-256color"
clone_if_missing https://github.com/Aloxaf/fzf-tab "$ZSH_CUSTOM/plugins/fzf-tab"
ok "oh-my-zsh configured."

if [ "$(basename "${SHELL:-}")" != "zsh" ]; then
    info "Changing the default shell to zsh..."
    sudo chsh -s "$(command -v zsh)" "$USER"
fi

# ---------------------------------------------------------------------------
# 4. Stow (last, so nothing overwrites the symlinks)
# ---------------------------------------------------------------------------
info "Applying dotfiles with stow..."
stow --restow --target="$HOME" *
ok "Dotfiles applied."

echo
ok "Done. Log out and back in (or reboot)."
