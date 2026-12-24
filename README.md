# NixOS configuration

![Repository layout: flake.nix, two hosts, shared modules](assets/banner.png)

```
flake.nix                 inputs (nixpkgs, home-manager, agenix, stylix, mango) + hosts
hosts/user.nix            your user (name set here, same on every host) + Home Manager (loads cli.nix, viewers.nix, yazi.nix, neovim.nix), zsh as login shell
hosts/services.nix        NetworkManager, PipeWire, keyd, udiskie (USB automount)
hosts/default.nix         NixOS internals for every host: boot, Nix (flakes, GC, store optimisation, daily auto-upgrade), systemd, locale
hosts/thinkpad/           laptop config + hardware-configuration.nix
hosts/thinktop/           thinktop (stationary PC) config + hardware-configuration.nix
modules/                  apps + external modules (each host lists the ones it uses)
  browsers.nix            Firefox, Tor Browser (+ Vimium)
  mango.nix               MangoWC compositor + greetd/tuigreet login: monitors, keybinds, look (from the old hyprland.conf)
  theme.nix               Stylix colours (Tokyo Night), cursor, default + extra fonts, "Terminal" font alias
  cli.nix                 shell (zsh + starship) + CLI tools: git, fzf, ripgrep, fd, zoxide, bat, eza, typst (Home Manager)
  viewers.nix             ghostty, mpv, zathura, swayimg, wpaperd (Home Manager)
  yazi.nix                yazi file manager (`y`): openers, duckdb previews, auto-layout (Home Manager)
  neovim.nix              Neovim: plugins from Nix, loaded by lazy.nvim; tinymist, typst treesitter (Home Manager)
  nvim/                   your Neovim Lua (init.lua, lua/, lsp/) + Typst preview window (preview/)
secrets/                  agenix: keys.nix (public keys), agenix-rules.nix (who decrypts what) + *.age (encrypted)
  backup.nix              agenix setup, nightly restic backup to S3, syncthing, KeePassXC, SSH key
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
   This first switch ends with agenix errors, because it can't decrypt anything yet. The
   system is still built and active; only what needs secrets is missing until step 4:
   Syncthing doesn't start (no cert/key), the backup fails, `~/.ssh/id_ed25519` is a dead link.
   It also creates `/etc/ssh/ssh_host_ed25519_key` with a random key and the right permissions.
4. Get the `.kdbx` onto this machine **without Syncthing** (it can't run yet, and with a
   fresh identity the other host would reject it anyway): USB stick (udiskie mounts it
   under `/run/media/andriberger/`), phone, or a download. Open it in KeePassXC (Super+B, installed by step 3).
   Replace the contents of `/etc/ssh/ssh_host_ed25519_key` with the host key from KeePassXC, print its public
   half (must match `<host>.host` in `secrets/keys.nix`) and switch again, now without errors:
   ```sh
   sudo nvim /etc/ssh/ssh_host_ed25519_key
   sudo ssh-keygen -y -f /etc/ssh/ssh_host_ed25519_key | sudo tee /etc/ssh/ssh_host_ed25519_key.pub
   sudo nixos-rebuild switch --flake .#thinkpad
   ```
5. Commit and push `hosts/thinkpad/` (and the stateVersion changes).

The config uses systemd-boot (in `hosts/default.nix`). If the installer set up GRUB, change it there first.

## Secrets (agenix)

The repo is public, so secrets are only ever committed **encrypted** (`secrets/*.age`).
`secrets/keys.nix` lists the **public** SSH keys, `secrets/agenix-rules.nix` who may
decrypt which secret. Private keys never go into the repo; `.gitignore` blocks everything
else in `secrets/`. Run the `agenix` command from `secrets/`; `backup.nix` sets `RULES` so
that it finds `agenix-rules.nix` (elsewhere: `export RULES=agenix-rules.nix` first).

Add a secret: list it in `agenix-rules.nix`, run `agenix -e <name>.age`,
then use it in a module with
`age.secrets.<name>.file = ../secrets/<name>.age;` (decrypted to `/run/agenix/<name>`).

### Every identity ahead of time

Per host, everything that makes up its identity is decided here, not at install time:

| what | public half | private half |
| --- | --- | --- |
| SSH host key | `keys.nix` (`<host>.host`) | KeePassXC, pasted in by hand |
| your SSH key | `keys.nix` (`<host>.andriberger`) | `ssh-<host>-andriberger.age` → `~/.ssh/id_ed25519` |
| Syncthing device ID | `backup.nix` (`devices`) | `syncthing-<host>-{cert,key}.age` |

The host key is the one thing restored by hand: with it agenix decrypts all the rest at
boot. NixOS only creates the file if it is missing, never replaces it. Only `machine-id` is new on every install.

Create the missing ones (example: thinkpad) on a machine whose user key is already in
`keys.nix` (today: thinktop), in a folder outside the repo, e.g. `mkdir -m 700 /tmp/ids && cd /tmp/ids`:
```sh
ssh-keygen -t ed25519 -N "" -C root@thinkpad        -f host   # host key
ssh-keygen -t ed25519 -N "" -C andriberger@thinkpad -f user   # your key
nix shell nixpkgs#syncthing -c syncthing generate --home=st   # prints the device ID
```
1. `host` (private) into KeePassXC, e.g. as entry "SSH host key thinkpad", key as note or attachment.
2. The two `.pub` lines into `secrets/keys.nix`, the device ID into `backup.nix` (`thinkpad.id`).
3. Encrypt the rest, re-encrypt the old secrets for the new keys, delete the folder:
   ```sh
   cd ~/__nixos__/secrets
   agenix -r                                          # new recipients
   agenix -e ssh-thinkpad-andriberger.age < /tmp/ids/user
   agenix -e syncthing-thinkpad-cert.age  < /tmp/ids/st/cert.pem
   agenix -e syncthing-thinkpad-key.age   < /tmp/ids/st/key.pem
   rm -rf /tmp/ids
   ```
4. Commit, push, then install thinkpad (see "Install a new machine"). If it already runs,
   replace its host key (step 4 there).

For a host that already has a key (e.g. your current `~/.ssh/id_ed25519` on thinktop),
encrypt that one instead of creating a new one, so its public half in `keys.nix` stays.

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

The ID comes from `~/.config/syncthing/{cert,key}.pem`, stored per host as
`secrets/syncthing-<host>-{cert,key}.age` (see "Every identity ahead of time"; for a
machine that already syncs, encrypt its existing files instead of generating new ones):
```sh
cd ~/__nixos__/secrets
agenix -e syncthing-thinktop-cert.age < ~/.config/syncthing/cert.pem
agenix -e syncthing-thinktop-key.age  < ~/.config/syncthing/key.pem
```
`secrets/backup.nix` uses them as soon as both files exist.

Read a machine's ID from its two secrets (for `devices` in `backup.nix`), without that machine:
```sh
d=$(mktemp -d -p "$XDG_RUNTIME_DIR")   # in memory, not on disk
agenix -d syncthing-thinkpad-cert.age > "$d/cert.pem"
agenix -d syncthing-thinkpad-key.age  > "$d/key.pem"
nix shell nixpkgs#syncthing -c syncthing device-id --home="$d"
rm -r "$d"
```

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
