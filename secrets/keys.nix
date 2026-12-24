# Public SSH keys of every host and user, the one place they are listed.
# Not secret. Read by agenix-rules.nix (who may decrypt what) and by
# backup.nix (writes the .pub files). null = not created yet (README).
#
# The private halves:
#   host         /etc/ssh/ssh_host_ed25519_key, kept in KeePassXC; install.sh asks
#                for it. Nothing else creates it (no SSH server), so it survives
#                reinstalls, and with it agenix can decrypt everything below.
#   andriberger  ~/.ssh/id_ed25519        from secrets/ssh-<host>-andriberger.age
{
  thinkpad = {
    host = "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIDPnigYPPTaBOFh52ezfnTGgDt7ZJNqeaOHU7HtjGtoy root@thinkpad";
    andriberger = "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIJd007ZFUPx4KvYC7nMQpTaWFcMbFT3e202SAWwfOSpO andriberger@thinkpad";
  };
  thinktop = {
    host = "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAICQgbesrBiIsNPOUTO/yV6+zRkal+M3vhLUlT1BPg84f root@thinktop";
    andriberger = "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIPssKiMFiuXihcW1zaOhEqfsGmQWcGMEefmWkC8DgDjF andriberger@thinktop";
  };
}
