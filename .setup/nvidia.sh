#!/usr/bin/env bash
set -euo pipefail

# Only runs on machines with an NVIDIA GPU.
if ! command -v lspci >/dev/null 2>&1 || ! lspci | grep -Ei 'vga|3d' | grep -qi nvidia; then
    echo "[i] No NVIDIA GPU found, skipping driver installation."
    exit 0
fi

echo "[i] Installing NVIDIA driver (nvidia-open-dkms)..."
sudo pacman -S --needed --noconfirm \
    nvidia-open-dkms \
    nvidia-utils \
    lib32-nvidia-utils \
    linux-firmware-nvidia \
    linux-headers \
    dkms

echo "[i] Configuring early module loading (dracut)..."
printf 'force_drivers+=" nvidia nvidia_modeset nvidia_uvm nvidia_drm "\n' \
    | sudo tee /etc/dracut.conf.d/nvidia.conf >/dev/null

echo "[i] Enabling modeset for Wayland..."
if ! grep -q 'nvidia_drm.modeset=1' /etc/default/grub; then
    # accepts both single and double quotes in GRUB_CMDLINE_LINUX_DEFAULT
    sudo sed -i \
        -e "s/^\(GRUB_CMDLINE_LINUX_DEFAULT='[^']*\)'/\1 nvidia_drm.modeset=1'/" \
        -e 's/^\(GRUB_CMDLINE_LINUX_DEFAULT="[^"]*\)"/\1 nvidia_drm.modeset=1"/' \
        /etc/default/grub
fi

echo "[i] Rebuilding initramfs and GRUB..."
if command -v dracut-rebuild >/dev/null 2>&1; then
    sudo dracut-rebuild
else
    sudo dracut --force --regenerate-all
fi
sudo grub-mkconfig -o /boot/grub/grub.cfg

echo "[✓] Driver configured. Reboot to apply."
