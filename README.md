# Nixfiles

> _Die Kunst und **Nix** als die Kunst!_

[![NixOS](https://img.shields.io/badge/NixOS-fafafa?style=for-the-badge&logo=nixos)](https://nixos.org)
[![Niri](https://img.shields.io/badge/Niri-1f1f1f?style=for-the-badge&logo=niri)](https://github.com/niri-wm/niri)
[![Neovim](https://img.shields.io/badge/Neovim-0f191f?style=for-the-badge&logo=neovim)](https://neovim.io)
[![Zsh](https://img.shields.io/badge/Zsh-ffffff?style=for-the-badge&logo=zsh)](https://www.zsh.org)

| Table of Contents |
| :---: |
| [Structure](#structure) |
| [Overview](#overview) |
| [Installation](#installation) |
| [Templates](#templates) |

## Structure

- `flake.nix`, `flake.lock`: inputs and outputs (NixOS configs + templates)
- `configuration.nix`: system-level configuration for `nykr`
- `hardware-configuration.nix`: hardware config for `nykr` (I run it on ThinkPad T480)
- `hosts/gestirn/`: system config for `gestirn` (VPS)
- `modules/noctalia.nix`: Noctalia shell configuration
- `home.nix`: Home Manager entry point
- `home-manager/`: per-program modules (
  - `git.nix`,
  - `zsh.nix`,
  - `nnn.nix`,
  - `direnv.nix`,
  - `niri.nix`,
  - `neovim.nix`,
  - `fastfetch.nix`,
  - `obs-studio.nix`,
  - `tidalcycles.nix`
  )
- `templates/rust/`, `templates/cpp/`, `templates/c/`: flake templates with dev shells
- `wallpapers/`: wallpapers (`nixos00.png`–`nixos03.png`)
- `.sops.yaml`: sops-nix rules for `hosts/gestirn/secrets.yaml`

## Overview

<img width="1920" height="1080" alt="nykr" src="https://github.com/user-attachments/assets/d89f744c-4a62-4223-98b2-9f89f1deff9b" />
<p align="center">
  <samp>nettzsu@nykr</samp>
</p>

This is my very first NixOS configuration; it will improve gradually.

It's a flake that uses `nixpkgs-unstable`. `nykr` is set up in `configuration.nix`, and everything about my user (shell, editor, terminal and so on) is managed by Home Manager, mostly as one small file per program in `home-manager/`.

I use Niri as my window manager, with Noctalia as the shell on top of it. Colors and fonts come from Stylix, so everything looks the same across apps.

The flake also builds `gestirn`, a personal VPS.

There are also small dev shell templates in `templates/` (`rust`, `cpp`, `c`) that I use for my projects.

## Installation

> [!WARNING]
> `hardware-configuration.nix` is specific to `nykr`. Generate your own
> before building, or the system may not boot. `hosts/gestirn/` is a
> separate VPS config.

**Step 1.** Clone the repo:
```sh
   git clone https://github.com/nettzsu/nixfiles ~/nixfiles
   cd ~/nixfiles
```

**Step 2.** Regenerate the hardware config:
```sh
   nixos-generate-config --show-hardware-config > hardware-configuration.nix
```

**Step 3.** Change the username (`nettzsu`) and hostname (`nykr`) to yours in `flake.nix`, `configuration.nix` and `home.nix`.

**Step 4.** Build and switch:
```sh
   sudo nixos-rebuild switch --flake .#nykr
```

To update inputs: `nix flake update`, then rebuild.

## Templates

Initialize a dev shell flake:

```sh
# Rust
nix flake init -t github:nettzsu/nixfiles#rust
# C++ 20
nix flake init -t github:nettzsu/nixfiles#cpp
# C 17
nix flake init -t github:nettzsu/nixfiles#c
```
