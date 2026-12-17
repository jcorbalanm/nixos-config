# nixos-config

Flake-based NixOS + Home Manager configuration for my two machines: a laptop and a desktop PC. Both run GNOME and share a single system module, with small per-host overrides.

- **Inputs:** `nixos-26.11` (nixpkgs), `release-26.11` (Home Manager), [zen-browser-flake](https://github.com/0xc000022070/zen-browser-flake)
- **Architecture:** `x86_64-linux`
- **User:** `jcorbalan`

<p align="center">
  <img src="svg/architecture.svg" alt="How flake.nix, the two hosts and the shared modules fit together" width="100%">
</p>

## Hosts

| Flake output     | Directory         | Imports `laptop.nix` |
| ---------------- | ----------------- | -------------------- |
| `nixos-portatil` | `hosts/portatil/` | yes                  |
| `nixos-pc`       | `hosts/pc/`       | no                   |

Each host directory holds its own `hardware-configuration.nix`, tracked in the repo, so the flake is self-contained and evaluates in pure mode (no `--impure`).

Each host sets `networking.hostName`. Laptop-only features (packages, aliases, the Vitals battery sensor) live in `modules/laptop.nix`, which only `hosts/portatil` imports; shared files have no per-host conditionals.

## Layout

```
.
├── flake.nix                  # inputs + mkHost helper, one nixosConfiguration per host
├── flake.lock
├── hosts/
│   ├── pc/                    # desktop: hostname, hardware config
│   └── portatil/              # laptop: hostname, laptop.nix, hardware config (NVIDIA PRIME)
├── modules/
│   ├── configuration.nix      # shared system config (boot, locale, GNOME, packages, services)
│   ├── home.nix               # Home Manager: user packages, zsh, git, VSCodium, user services
│   ├── dconf.nix              # GNOME/app settings, generated with dconf2nix
│   └── laptop.nix             # laptop-only: macchanger, MAC and battery aliases, Vitals battery sensor
└── .github/workflows/
    ├── validate.yml           # build every host on push/PR to master
    └── flake-update.yml       # weekly flake.lock update with auto-merge
```

## What's in it

**System (`modules/configuration.nix`)**
- systemd-boot, NetworkManager, Spanish locale/keyboard (`es_ES.UTF-8`, `es`), `Europe/Madrid` timezone
- GNOME on GDM, plus a set of GNOME Shell extensions and icon themes
- zsh as the login shell, flakes enabled, Nix channels disabled
- Virtualisation: libvirt/virt-manager, rootless Docker, distrobox
- Services: Syncthing, Tailscale, CUPS printing, usbmuxd (iOS tethering), AppImage support, Steam
- OpenSSH with key-only auth, reachable **only over Tailscale** (port 22 opened on `tailscale0`)
- Weekly unattended upgrades (`system.autoUpgrade`) pulled straight from this GitHub repo, Saturdays at 04:00

**User (`modules/home.nix`)**
- Desktop apps (Zen Browser, Firefox, Spotify, Vesktop, Obsidian, GitKraken, REAPER + SWS, …)
- zsh with oh-my-zsh, autosuggestions, syntax highlighting, starship, direnv and pay-respects
- Git with GPG-signed commits by default
- VSCodium with a few extensions
- A `squeezelite` user service (Logitech Media Server player)

**GNOME settings (`modules/dconf.nix`)**
Exported with [dconf2nix](https://github.com/nix-community/dconf2nix). Includes keybindings (`Super+T` → Black Box terminal), enabled extensions, top bar layout, Nautilus/file chooser preferences, night light, and more.

## Usage

The machines build straight from GitHub, so a local clone is optional: it's only needed to edit the config, and it can live anywhere.

Apply the latest `master` from GitHub (what the `update` alias does):

```sh
sudo nixos-rebuild switch --refresh --flake github:jcorbalanm/nixos-config#$HOST
```

`--refresh` skips Nix's cached copy of the repo, so you always get the newest commit.

To try local, unpushed changes, run this from your clone instead:

```sh
sudo nixos-rebuild switch --flake .#$HOST
```

Or build a specific host without switching:

```sh
nix build .#nixosConfigurations.nixos-pc.config.system.build.toplevel
```

The usual flow is: edit in a clone, commit, push. Both machines pick the change up on their next `update` or Saturday auto-upgrade.

### Shell aliases

| Alias                          | Where           | Does                                                                     |
| ------------------------------ | --------------- | ------------------------------------------------------------------------ |
| `update`                       | both            | Rebuild from GitHub `master` (command above), output piped through `nom` |
| `change-mac` / `restore-mac`   | laptop          | Randomise / restore the Wi-Fi MAC address with `macchanger`              |
| `enable-battery-conservation`  | laptop          | Cap charging (Lenovo conservation mode) via `ideapad_acpi` sysfs         |
| `disable-battery-conservation` | laptop          | Charge to 100%                                                           |

Shared aliases are in `modules/home.nix`, laptop ones in `modules/laptop.nix`.

Updating flake inputs is normally left to CI (see below), but can be done by hand with `nix flake update`.

### Installing on a new machine

1. Install NixOS normally.
2. Clone this repo.
3. Create `hosts/<name>/`, copy `/etc/nixos/hardware-configuration.nix` into it, and add a `default.nix` that imports `./hardware-configuration.nix` and `../../modules/configuration.nix` (plus `../../modules/laptop.nix` on a laptop), and sets `networking.hostName`.
4. Register it in `flake.nix` with `mkHost`, and add it to both CI matrices.
5. `git add` the new files (flakes only see tracked files), then `sudo nixos-rebuild switch --flake .#<hostname>`.

If you repartition or reinstall a machine, regenerate its hardware config (`nixos-generate-config --show-hardware-config`) and commit it, since the disk UUIDs will have changed.

## CI

<p align="center">
  <img src="svg/update-cycle.svg" alt="Weekly update cycle: flake.lock update and build in GitHub Actions, merge to master, then Saturday autoUpgrade on each machine" width="100%">
</p>

Both workflows build each host's full system closure, real hardware config included, on a GitHub runner.

- **`validate.yml`** builds `nixos-portatil` and `nixos-pc` on every push and pull request to `master`.
- **`flake-update.yml`** runs every Monday at 06:00 UTC (or manually):
  1. runs `nix flake update` and pushes the result to a `flake-update` branch;
  2. builds both hosts from that branch;
  3. if both build, fast-forwards `master` and deletes the branch;
  4. if either fails, opens a pull request for manual review.

Together with `system.autoUpgrade`, this means a lockfile bump that builds on Monday reaches both machines automatically that Saturday.
