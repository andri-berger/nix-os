# agenix: who can decrypt which secret. Public keys come from keys.nix.
# Not imported by the system; used only by the `agenix` CLI, run from here
# (agenix looks for secrets.nix by default, hence RULES):
#   Create/edit a secret:  cd secrets && RULES=agenix-rules.nix agenix -e example.age
#   After adding a key:    cd secrets && RULES=agenix-rules.nix agenix -r   (re-encrypts everything)
# Rules for files that don't exist yet are fine: -r skips them.
let
  keys = import ./keys.nix;
  set = builtins.filter (k: k != null); # drop keys not created yet

  # You: every user key may edit every secret, so agenix -e works on both machines.
  you = set [
    keys.thinkpad.andriberger
    keys.thinktop.andriberger
  ];
  all = you ++ set [
    keys.thinkpad.host
    keys.thinktop.host
  ];

  # A host's own identity: only that host + you, never another host.
  identity = host: {
    "ssh-${host}-andriberger.age".publicKeys = you ++ set [ keys.${host}.host ];
    "ssh-${host}-root.age".publicKeys = you ++ set [ keys.${host}.host ];
    "syncthing-${host}-cert.age".publicKeys = you ++ set [ keys.${host}.host ];
    "syncthing-${host}-key.age".publicKeys = you ++ set [ keys.${host}.host ];
  };
in
{
  "restic-password.age".publicKeys = all;
  "restic-aws.age".publicKeys = all;
}
// identity "thinkpad"
// identity "thinktop"
