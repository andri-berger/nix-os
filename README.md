# NixOS configuration

![Repository layout: flake.nix, two hosts, shared modules](assets/banner.png)

```
flake.nix                 inputs (nixpkgs, home-manager, agenix, stylix, mango) + hosts
install.sh                install a host from the ISO without Calamares (see below)
hosts/user.nix            your user (name set here, same on every host) + Home Manager (loads cli.nix, viewers.nix, yazi.nix, neovim.nix), zsh as login shell
hosts/services.nix        NetworkManager, PipeWire, keyd, udiskie (USB automount)
hosts/default.nix         NixOS internals for every host: boot, Nix (flakes, GC, store optimisation, daily auto-upgrade), systemd, locale
hosts/thinkpad/           laptop config + hardware-configuration.nix
hosts/thinktop/           thinktop (stationary PC) config + hardware-configuration.nix
modules/                  apps + external modules (each host lists the ones it uses)
  browsers.nix            Firefox, Chromium, Tor Browser (+ Vimium)
  mango.nix               MangoWC compositor + greetd/tuigreet login: monitors, keybinds, look (from the old hyprland.conf)
  theme.nix               Stylix colours (Tokyo Night), cursor, default + extra fonts, "Terminal" font alias
  cli.nix                 shell (zsh + starship) + CLI tools: git, fzf, ripgrep, fd, zoxide, bat, eza, typst (Home Manager)
  viewers.nix             ghostty, mpv, zathura, swayimg, wpaperd (Home Manager)
  yazi.nix                yazi file manager (`y`): openers, duckdb previews, auto-layout (Home Manager)
  neovim.nix              Neovim: plugins from Nix, loaded by lazy.nvim; tinymist, typst treesitter (Home Manager)
  nvim/                   your Neovim Lua (init.lua, lua/, lsp/) + Typst preview window (preview/)
secrets/                  agenix: secrets.nix (public keys) + *.age (encrypted)
  backup.nix              agenix setup, nightly restic backup to S3, syncthing
```

## Install a new machine

1. Install NixOS with the graphical installer (Calamares): UEFI, user `andriberger`,
   hostname `thinkpad` or `thinktop`. Reboot into it.
2. Clone this repo and take over the generated hardware config:
   ```sh
   nix-shell -p git
   git clone https://github.com/<you>/<repo>.git ~/__nixos__ && cd ~/__nixos__
   cp /etc/nixos/hardware-configuration.nix hosts/thinkpad/
   grep stateVersion /etc/nixos/configuration.nix   # put this value in hosts/thinkpad/default.nix and hosts/user.nix
   ```
3. Switch to the flake:
   ```sh
   sudo nixos-rebuild switch --flake .#thinkpad --option experimental-features "nix-command flakes"
   ```
4. Commit and push `hosts/thinkpad/` (and the stateVersion changes).

The config uses systemd-boot (in `hosts/default.nix`). If the installer set up GRUB, change it there first.

### Without Calamares (no mouse): install over SSH

Boot the NixOS ISO on the new machine, then on its keyboard (Ctrl+Alt+T for a terminal):
```sh
passwd                      # password for the live user "nixos"
sudo systemctl start sshd
ip -br a                    # note the IP
```
From another machine (`ssh nixos@<ip>`), check the disk name, then run `install.sh` from this repo:
```sh
lsblk                       # e.g. /dev/nvme0n1
curl -LO https://raw.githubusercontent.com/<you>/<repo>/main/install.sh
sudo bash install.sh thinktop /dev/nvme0n1          # or add --luks for disk encryption
```
It erases the disk (asks first): 1 GiB EFI + ext4 root (inside LUKS with `--luks`), takes over
the generated hardware config, creates the SSH host key for agenix, installs the flake and
asks for your user's password. At the end it prints what to commit (hardware config, host key).

## Secrets (agenix)

The repo is public, so secrets are only ever committed **encrypted** (`secrets/*.age`).
`secrets/secrets.nix` lists the **public** keys allowed to decrypt them. Private keys
never go into the repo; `.gitignore` blocks everything else in `secrets/`.

Add a new machine as a recipient (once per host):
```sh
# On the new machine: create its host key if it has none, then print the public half
sudo ssh-keygen -t ed25519 -N "" -f /etc/ssh/ssh_host_ed25519_key   # skip if it exists
cat /etc/ssh/ssh_host_ed25519_key.pub
```
Put that line in `secrets/secrets.nix`, then on a machine that already has your user key run
`cd secrets && agenix -r`, commit, push, pull on the new machine and rebuild.

Add a secret: list it in `secrets/secrets.nix`, run `cd secrets && agenix -e <name>.age`,
then use it in a module with
`age.secrets.<name>.file = ../secrets/<name>.age;` (decrypted to `/run/agenix/<name>`).

## Backups (restic)

`secrets/backup.nix` switches on once `secrets/restic-password.age` and
`secrets/restic-aws.age` exist:
```sh
cd secrets
agenix -e restic-password.age   # paste the repository password
agenix -e restic-aws.age        # AWS_ACCESS_KEY_ID=...  and  AWS_SECRET_ACCESS_KEY=...
```
Then rebuild. It runs daily at 22:00 (`systemctl status restic-backups-default`).
Manual use (`restic-default` already knows repo, password and keys):
```sh
sudo restic-default snapshots
sudo restic-default restore latest --target /tmp/recovered --include /home/andriberger
```

## Syncthing device ID (keep it across reinstalls)

The ID comes from `~/.config/syncthing/{cert,key}.pem`. Store them once per host as
secrets, and every fresh install of that host gets the same ID back. In
`secrets/secrets.nix` (only that host + you, never another host):
```nix
"syncthing-thinktop-cert.age".publicKeys = [ andriberger thinktop ];
"syncthing-thinktop-key.age".publicKeys = [ andriberger thinktop ];
```
Then, on that machine:
```sh
cd ~/__nixos__/secrets
agenix -e syncthing-thinktop-cert.age < ~/.config/syncthing/cert.pem
agenix -e syncthing-thinktop-key.age  < ~/.config/syncthing/key.pem
git add syncthing-thinktop-*.age && sudo nixos-rebuild switch --flake ..#thinktop
```
`secrets/backup.nix` uses them as soon as both files exist. After a reinstall, restore
`/etc/ssh/ssh_host_ed25519_key` (from your password manager) before the first rebuild.

## Automatic updates

`hosts/default.nix` upgrades every machine daily from the repo on GitHub
(set `repo` there), using the newest `nixos-26.11` nixpkgs. Only what you push
is applied. To update all inputs and pin them: `nix flake update`, test, commit, push.

## Common tasks

- Update inputs: `nix flake update`
- Format: `nix fmt`
- Rename your user: change `username` in `hosts/user.nix`
- Add a host: create `hosts/<name>/` (importing `../default.nix` and the modules it needs, like the others), add `<name> = mkHost "<name>";` in `flake.nix`

## License

[MIT](LICENSE). Code ported from other projects keeps its original license and notice.
