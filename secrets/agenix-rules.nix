# agenix: who can decrypt which secret. Only PUBLIC keys go here.
# Not imported by the system; used only by the `agenix` CLI, run from here:
#   Create/edit a secret:  cd secrets && agenix -e example.age
#   After adding a key:    cd secrets && agenix -r   (re-encrypts everything)
let
  # thinkpad = "";
  thinktop = "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAICQgbesrBiIsNPOUTO/yV6+zRkal+M3vhLUlT1BPg84f root@thinktop";
  andriberger = "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIPssKiMFiuXihcW1zaOhEqfsGmQWcGMEefmWkC8DgDjF andriberger@thinktop";

  all = [ andriberger thinktop ];
in
{
  "restic-password.age".publicKeys = all;
  "restic-aws.age".publicKeys = all;
  "restic-wifi.age".publicKeys = all;
}
