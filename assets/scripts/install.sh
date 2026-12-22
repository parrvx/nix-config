#!/usr/bin/env bash
set -euo pipefail

# Colors for visual feedback
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
RED='\033[0;31m'
NC='\033[0m'

echo -e "${GREEN}=== Nixtrix Automated Installer ===${NC}\n"

# Ensure script is run as root
if [ "$EUID" -ne 0 ]; then
  echo -e "${RED}Please run as root (e.g., sudo bash ~/nix-config/assets/scripts/install.sh)${NC}"
  exit 1
fi

# 1. Target disk selection
lsblk -d -p -n -l -o NAME,SIZE,MODEL | grep -v "loop\|sr0"
echo ""
read -rp "Enter target disk (e.g., /dev/nvme0n1 or /dev/sda): " DISK

if [ ! -b "$DISK" ]; then
  echo -e "${RED}Error: Device '$DISK' not found.${NC}"
  exit 1
fi

read -rp "Swap partition size in GB (default: 8): " SWAP_GB
SWAP_GB=${SWAP_GB:-8}

echo -e "\n${RED}WARNING: ALL DATA ON $DISK WILL BE ERASED!${NC}"
read -rp "Type 'YES' to continue: " CONFIRM
if [ "$CONFIRM" != "YES" ]; then
  echo "Installation aborted."
  exit 0
fi

# Set partition suffix (p1/p2/p3 for nvme/mmcblk, 1/2/3 for sda/vda)
if [[ "$DISK" == *"nvme"* ]] || [[ "$DISK" == *"mmcblk"* ]]; then
  PART_PREFIX="${DISK}p"
else
  PART_PREFIX="${DISK}"
fi

# 2. GPT + UEFI partitioning
echo -e "\n${YELLOW}[1/6] Partitioning $DISK...${NC}"
parted -s "$DISK" -- mklabel gpt
parted -s "$DISK" -- mkpart root ext4 512MB "-${SWAP_GB}GB"
parted -s "$DISK" -- mkpart swap linux-swap "-${SWAP_GB}GB" 100%
parted -s "$DISK" -- mkpart ESP fat32 1MB 512MB
parted -s "$DISK" -- set 3 esp on
udevadm settle

# 3. Formatting partitions
echo -e "${YELLOW}[2/6] Formatting partitions...${NC}"
mkfs.ext4 -F -L nixos "${PART_PREFIX}1"
mkswap -L swap "${PART_PREFIX}2"
mkfs.fat -F 32 -n boot "${PART_PREFIX}3"
udevadm settle

# 4. Mounting filesystems
echo -e "${YELLOW}[3/6] Mounting filesystems to /mnt...${NC}"
mount /dev/disk/by-label/nixos /mnt
mkdir -p /mnt/boot
mount -o umask=0077 /dev/disk/by-label/boot /mnt/boot
swapon /dev/disk/by-label/swap

# 5. Hardware configuration and Flake setup
echo -e "${YELLOW}[4/6] Generating hardware-configuration.nix and configuring Flake...${NC}"
nixos-generate-config --root /mnt

mkdir -p /mnt/home/parrvx
cp -r /home/parrvx/nix-config /mnt/home/parrvx/nix-config
cp /mnt/etc/nixos/hardware-configuration.nix /mnt/home/parrvx/nix-config/modules/hosts/nixos/hardware-configuration.nix

# Update hardcoded swap UUID in configuration.nix to match the newly created swap partition
NEW_SWAP_UUID=$(blkid -s UUID -o value "${PART_PREFIX}2")
sed -i "s|dba03ad9-c3ac-47f2-81f6-a5e0c614801e|${NEW_SWAP_UUID}|g" \
  /mnt/home/parrvx/nix-config/modules/hosts/nixos/configuration.nix

# Automatically adjust kernel parameters if the target machine is not AMD
if ! grep -qi "amd" /proc/cpuinfo; then
  echo -e "${YELLOW}Non-AMD CPU detected: removing amd_pstate=active...${NC}"
  sed -i 's/"amd_pstate=active"//g' /mnt/home/parrvx/nix-config/modules/hosts/nixos/configuration.nix
fi

# Preserve Wi-Fi networks connected during the Live ISO session
if [ -d /etc/NetworkManager/system-connections ] && [ "$(ls -A /etc/NetworkManager/system-connections)" ]; then
  mkdir -p /mnt/etc/NetworkManager/system-connections
  cp -r /etc/NetworkManager/system-connections/* /mnt/etc/NetworkManager/system-connections/
  chmod 600 /mnt/etc/NetworkManager/system-connections/*
fi

# Initialize Git repository if .git does not exist (prevents git add failure)
cd /mnt/home/parrvx/nix-config
if [ ! -d .git ]; then
  git init -b main
fi
git config --global --add safe.directory /mnt/home/parrvx/nix-config
git add .

# 6. Build and install NixOS
echo -e "${YELLOW}[5/6] Installing NixOS via Flake (this may take a few minutes)...${NC}"
nixos-install --no-root-passwd --flake /mnt/home/parrvx/nix-config#nixos

# 7. Post-install: user passwords, permissions, and Home Manager setup
echo -e "${YELLOW}[6/6] Configuring 'parrvx' user and applying Home Manager...${NC}"
cp /etc/resolv.conf /mnt/etc/resolv.conf
nixos-enter --root /mnt -c '
  chown -R parrvx:users /home/parrvx
  echo "parrvx:nixos" | chpasswd
  echo "root:nixos" | chpasswd
  su - parrvx -c "nh home switch /home/parrvx/nix-config -c parrvx@nixos"
'

echo -e "\n${GREEN}=== Installation Completed Successfully! ===${NC}"
echo -e "Default password for 'root' and 'parrvx': ${YELLOW}nixos${NC} (change it with 'passwd' after rebooting)."
echo -e "Remove the USB drive and run: ${GREEN}sudo reboot${NC}"
