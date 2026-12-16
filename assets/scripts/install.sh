#!/usr/bin/env bash
set -euo pipefail

# Cores para feedback visual
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
RED='\033[0;31m'
NC='\033[0m'

echo -e "${GREEN}=== Instalador Automatizado Nixtrix ===${NC}\n"

# Garante execução como root
if [ "$EUID" -ne 0 ]; then
  echo -e "${RED}Por favor, execute como root (ex: sudo nixos-install)${NC}"
  exit 1
fi

# 1. Escolha do disco
lsblk -d -p -n -l -o NAME,SIZE,MODEL | grep -v "loop\|sr0"
echo ""
read -rp "Digite o disco de destino (ex: /dev/nvme0n1 ou /dev/sda): " DISK

if [ ! -b "$DISK" ]; then
  echo -e "${RED}Erro: Dispositivo '$DISK' não encontrado.${NC}"
  exit 1
fi

read -rp "Tamanho da partição Swap em GB (padrão: 8): " SWAP_GB
SWAP_GB=${SWAP_GB:-8}

echo -e "\n${RED}ATENÇÃO: TODOS OS DADOS EM $DISK SERÃO APAGADOS!${NC}"
read -rp "Digite 'SIM' para continuar: " CONFIRM
if [ "$CONFIRM" != "SIM" ]; then
  echo "Instalação cancelada."
  exit 0
fi

# Define o sufixo das partições (p1/p2/p3 para nvme/mmcblk, 1/2/3 para sda/vda)
if [[ "$DISK" == *"nvme"* ]] || [[ "$DISK" == *"mmcblk"* ]]; then
  PART_PREFIX="${DISK}p"
else
  PART_PREFIX="${DISK}"
fi

# 2. Particionamento GPT + UEFI
echo -e "\n${YELLOW}[1/6] Particionando $DISK...${NC}"
parted "$DISK" -- mklabel gpt
parted "$DISK" -- mkpart root ext4 512MB "-${SWAP_GB}GB"
parted "$DISK" -- mkpart swap linux-swap "-${SWAP_GB}GB" 100%
parted "$DISK" -- mkpart ESP fat32 1MB 512MB
parted "$DISK" -- set 3 esp on
udevadm settle

# 3. Formatação
echo -e "${YELLOW}[2/6] Formatando partições...${NC}"
mkfs.ext4 -F -L nixos "${PART_PREFIX}1"
mkswap -L swap "${PART_PREFIX}2"
mkfs.fat -F 32 -n boot "${PART_PREFIX}3"

# 4. Montagem
echo -e "${YELLOW}[3/6] Montando sistemas de arquivos em /mnt...${NC}"
mount /dev/disk/by-label/nixos /mnt
mkdir -p /mnt/boot
mount -o umask=0077 /dev/disk/by-label/boot /mnt/boot
swapon /dev/disk/by-label/swap

# 5. Configuração de Hardware e Cópia do Flake
echo -e "${YELLOW}[4/6] Gerando hardware-configuration.nix e copiando Flake...${NC}"
nixos-generate-config --root /mnt

mkdir -p /mnt/home/parrvx
cp -r /home/parrvx/nix-config /mnt/home/parrvx/nix-config
cp /mnt/etc/nixos/hardware-configuration.nix /mnt/home/parrvx/nix-config/modules/hosts/nixos/hardware-configuration.nix

# Ajuste automático caso a nova máquina não seja AMD (ex: Intel)
if ! grep -qi "amd" /proc/cpuinfo; then
  echo -e "${YELLOW}CPU não-AMD detectada: removendo amd_pstate=active...${NC}"
  sed -i 's/"amd_pstate=active"//g' /mnt/home/parrvx/nix-config/modules/hosts/nixos/configuration.nix
fi

# Garante que o Git reconheça os arquivos novos no flake
cd /mnt/home/parrvx/nix-config
git config --global --add safe.directory /mnt/home/parrvx/nix-config
git add .

# 6. Build e Instalação do NixOS
echo -e "${YELLOW}[5/6] Instalando NixOS via Flake (isso pode levar alguns minutos)...${NC}"
nixos-install --no-root-passwd --flake /mnt/home/parrvx/nix-config#nixos

# 7. Pós-instalação: senhas, permissões e script de primeiro boot do Home Manager
echo -e "${YELLOW}[6/6] Configurando usuário 'parrvx' e permissões...${NC}"
nixos-enter --root /mnt -c '
  chown -R parrvx:users /home/parrvx/nix-config
  echo "parrvx:nixos" | chpasswd
  echo "root:nixos" | chpasswd
'

# Cria um serviço systemd de execução única para aplicar o Home Manager no 1º boot
mkdir -p /mnt/etc/systemd/system
cat << 'EOF' > /mnt/etc/systemd/system/firstboot-hm.service
[Unit]
Description=Aplica Home Manager no primeiro boot
After=network-online.target local-fs.target
Wants=network-online.target
ConditionPathExists=!/home/parrvx/.hm-initialized

[Service]
Type=oneshot
User=parrvx
Environment=HOME=/home/parrvx
Environment=USER=parrvx
ExecStart=/bin/sh -c 'nh home switch /home/parrvx/nix-config -c parrvx@nixos && touch /home/parrvx/.hm-initialized'

[Install]
WantedBy=multi-user.target
EOF

nixos-enter --root /mnt -c 'systemctl enable firstboot-hm.service'

echo -e "\n${GREEN}=== Instalação Concluída com Sucesso! ===${NC}"
echo -e "Senha padrão definida para 'root' e 'parrvx': ${YELLOW}nixos${NC} (altere com 'passwd' após reiniciar)."
echo -e "Remova o pen drive e execute: ${GREEN}sudo reboot${NC}"
