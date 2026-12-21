# agenix: who can decrypt which secret. Only PUBLIC keys go here.
# Not imported by the system; used only by the `agenix` CLI, run from here:
#   Create/edit a secret:  cd secrets && agenix -e example.age
#   After adding a key:    cd secrets && agenix -r   (re-encrypts everything)
let
  # Your user key (to edit secrets):  cat ~/.ssh/id_ed25519.pub
  admin-0 = "ssh-ed25519 AAAA... admin-0";

  # Host keys (to decrypt at boot):   cat /etc/ssh/ssh_host_ed25519_key.pub
  thinkpad = "ssh-ed25519 AAAA... root@thinkpad";
  thinktop = "ssh-ed25519 AAAA... root@thinktop";

  all = [ admin-0 thinkpad thinktop ];
in
{
  # "example.age".publicKeys = all;

  # restic backup (backup.nix)
  "restic-password.age".publicKeys = all;
  "restic-aws.age".publicKeys = all;
}
