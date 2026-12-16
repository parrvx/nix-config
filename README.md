# nix-config

Declarative and modular **NixOS** and **Home Manager** configuration based on Flakes (`nixos-unstable`), focused on minimalism, low latency, network privacy, and memory efficiency with **River** (Wayland) and a **Matrix (`#13f507`)** theme.

![nightcitty](./assets/nightcitty.jpg)

## Repository Architecture

```text
nix-config/
├── assets/                 # Wallpapers and helper scripts (installation and modes)
├── modules/
│   ├── home/
│   │   ├── users/parrvx/   # User packages, Git, and Home Manager configurations
│   │   └── wm/river/       # River compositor, Foot (server), Fuzzel, Mako, and wlr-which-key
│   ├── hosts/
│   │   ├── live/           # Bootable Live ISO configuration with built-in installer and isolation
│   │   └── nixos/        # Main host (AMD hardware, NVMe, zram, earlyoom)
│   ├── packages/           # Isolated wrappers (mytmux and myhelix)
│   ├── shell/              # On-demand development environments (devShells)
│   └── system/             # PipeWire, private networking, autologin, direnv, nh, and specialisations
└── flake.nix               # Flake entry point


```

---

## Networking, Security, and Privacy

Settings applied to both the installed system and the Live ISO:

* **MAC Address Spoofing:** Automatic MAC address randomization in `NetworkManager` when connecting to Wi-Fi or Ethernet networks (keeping standard scanning for compatibility with Realtek/MediaTek chipsets).
* **Encrypted DNS:** `systemd-resolved` configured with **DNS-over-TLS** (`Quad9` and `Cloudflare`) and DNSSEC validation.
* **On-Demand Tor:** Active Tor client service (`127.0.0.1:9050`), paired with `tor-browser` and `torsocks` for anonymous routing via terminal (`torsocks <command>`).
* **Firewall, Firmware & Isolation (Live ISO):** Firewall enabled by default; on the Live ISO, `enableRedistributableFirmware` ensures broad Wi-Fi card support, while `udisks2` and `avahi` are disabled to prevent automatic mounting of internal host disks and local network discovery.

---

## Main Commands

### System and Home Manager Management

Since `NH_FLAKE` already points to `~/nix-config`, `nh` commands work from any directory:

| Action | Command |
| --- | --- |
| **Apply System changes** | `nh os switch -H nixos` |
| **Apply User changes** | `nh home switch -c parrvx@nixos` |
| **Update inputs (`flake.lock`)** | `nix flake update --flake ~/nix-config` |
| **Validate Flake syntax and checks** | `nix flake check ~/nix-config` |
| **Format all `.nix` files** | `nix fmt ~/nix-config` |
| **Clean old generations and garbage** | `nh clean all` |

### Specialisations (Boot Profiles)

Isolated profiles selectable directly from the boot menu (`systemd-boot`):

* **`nixos` (Default):** Lightweight daily-driver environment.
* **`pentest`:** Enables `libvirtd`/QEMU/KVM (with TPM), `virt-manager`, `wireshark` without `sudo`, and `virbr0` bridge rules.
* **`fpv`:** Enables Steam, controller support (`uinput` + `udev` rules), and `espeak-ng` narration for simulators.

---

## Live ISO and Installation

### Build the ISO Image

To build the custom ISO (with River, Home Manager, Wi-Fi firmware, copied flake, and cached `devShells` for offline use):

```bash
nix build ~/nix-config#iso


```

The `.iso` file will be generated in `result/iso/`.

### Flash to a USB Drive

Replace `/dev/sdX` with the correct device identified via `lsblk`:

```bash
sudo dd if=result/iso/*.iso of=/dev/sdX bs=4M status=progress oflag=sync


```

### Connect to Wi-Fi on Live USB

Open the terminal (`Super + Shift + Enter`) and run:

```bash
nmtui


```

### Install on a New Machine

1. Boot from the USB drive (autologin will launch **River** directly).
2. Open the terminal (`Super + Shift + Enter` or `Super + D` -> `t`).
3. Run the built-in installation script:

```bash
sudo nixos-install


```

*(Default password for user `parrvx` in the Live environment: `nixos`)*

---

## Development Environments (`devShells`)

Load heavy tools only when needed without cluttering the global system:

```bash
nix develop ~/nix-config#default   # Base utilities: gitui, delta, yazi, skim, carapace, zoxide
nix develop ~/nix-config#python    # Python 3 (Polars, DuckDB), Pyright, and Typst
nix develop ~/nix-config#rust      # Rustc, Cargo, rust-analyzer, Clippy, Rustfmt, and Rustlings
nix develop ~/nix-config#pentest   # Nmap, Masscan, Gobuster, FFuf, SQLMap, Burp, ZAP, Metasploit, Hashcat, etc.


```

---

## Main Keybindings (River WM)

### Interactive Menus (`wlr-which-key`)

* `Super + D`: **Apps** (`t` Tmux Terminal, `m` Matrix/Iamb)
* `Super + S`: **System** (`d` Shutdown, `r` Reboot, `s` Suspend, `h` Hibernate, `t` Bottom, `v` Volume, `x` Toggle Tor)
* `Super + N`: **Nix** (`t` Flake Check, `r` Rebuild OS + Home, `c` Clean Trash & Store)
* `Super + M`: **Modes** (`t` Terminal Mode)
* `Super + G`: **Games** (`f` Factorio)

### Applications and Utilities

* `Super + X`: Application launcher (**Fuzzel**)
* `Super + W`: Web browser (**Firefox**)
* `Super + Shift + Enter`: New lightweight terminal (`footclient`)
* `Super + Shift + P`: Password manager (**Passage** via Fuzzel)
* `Super + Shift + S`: Area screenshot to clipboard (`grim` + `slurp`)
* `Super + Shift + R`: Reload River configuration

### Windows, Tags, and Layouts (`rivertile`)

* `Super + C`: Close window
* `Super + Enter`: Promote window to main area (`zoom`)
* `Super + Space`: Toggle floating mode
* `Super + F`: Toggle fullscreen
* `Super + F11`: Enter/Exit **Passthrough** mode (sends all keybindings to VMs)
* `Super + J / K`: Focus next / previous window (`+ Shift` swaps position)
* `Super + H / L`: Decrease / Increase main window ratio (`+ Shift` changes main count)
* `Super + Arrows`: Change main area location (`top`, `bottom`, `left`, `right`)
* `Super + 1..9`: Switch Tag (`+ Shift` moves window, `+ Ctrl` views multiple tags, `0` shows all)

### Tmux (`mytmux`)

* `Prefix + |` or `-`: Split pane horizontally/vertically preserving the current directory
* `Prefix + h/j/k/l`: Navigate between panes
* `Prefix + f`: Quick session/window switcher with **Skim**
* `Ctrl + T` / `Alt + C` / `Ctrl + R`: Fuzzy search for files (with `bat` preview), directories, and command history
