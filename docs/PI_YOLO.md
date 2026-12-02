# Pi YOLO mode

[Documentation index](./README.md) · [Package maintenance](../home-manager/common/pi/scripts/README.md)

This repository's `/yolo` command provides fast approval for permission checks
without disabling the permission policy's explicit denials.

## Usage

```text
/yolo       # toggle the current session
/yolo on    # enable
/yolo off   # disable
```

Changing the mode saves session-local state without reloading Pi or resetting
other extensions' modes, including fast and footer modes. It does not change
the permission-system configuration. Restart Pi after a Home Manager activation
to load updated packages and settings.

## What YOLO changes

The published `@valdo766hi/pi-yolo` package listens for the permission system's
`permissions:ui_prompt` event and approves the matching permission dialog. The
native policy evaluates first; final denials do not open an approval prompt.

| Policy result | YOLO off | YOLO on |
| --- | --- | --- |
| `allow` | allowed | allowed |
| `ask` | prompts or follows the configured authorizer | matching UI prompts auto-approved |
| `deny` | blocked | blocked |

The overlay is a best-effort UI integration, not a replacement for permission
evaluation. Approval is scoped to request IDs and the synchronous UI call after
an event; malformed events and overlapping request IDs cannot arm it, and an
unused arm expires at the next microtask. Unrelated selectors are left untouched.
Custom inline dialogs expose no request identity: another extension opening one
synchronously from that same event remains an integration limit. Do not assume
YOLO approves noninteractive requests or custom authorizers without a supported
dialog.

Outside-project reads, writes, and commands require approval with YOLO off
and are auto-approved with YOLO on. Temporary entries, the Nix store, selected
Pi package/skill directories, and SSH authentication paths remain allowlisted.
Explicit path, tool, and Bash denials still apply in either mode; SSH has the
narrower protection described below.

YOLO is not a general unrestricted mode. In particular, it does not turn a
`deny` rule into an `allow` rule. It does auto-approve rules configured as
`ask`, including the Bash fallback. `sudo`, `doas`, and `git clean` are denied.

## Protected rules in this configuration

The permission policy continues to deny, among other things:

- secret files such as `.env`, GnuPG, AWS, Kubernetes, Docker, npm,
  GitHub, SOPS age keys, and agent login files, including `auth.json` backups;
- broad access to Pi state (including sessions and settings), other agents'
  state, and home/configuration directory roots;
- destructive commands such as `rm *`, `srm *`, `shred *`, `truncate *`,
  filesystem/volume formatting, deletion, and partitioning commands, recursive
  ownership/permission changes, and system power commands;
- privilege escalation (`sudo`, `doas`, `su`, `pkexec`) and host activation
  commands (`nixos-rebuild`, `darwin-rebuild`, `home-manager switch`);
- forced Git pushes, remote branch/tag deletes, hard resets, `git clean`, and
  repo-wide working-tree discards (`git checkout .`, `git restore .`).

The source policy is
[`config.json`](../home-manager/common/pi/extensions/pi-permission-system/config.json).

## SSH authentication

Use normal SSH, without a wrapper or extra system prompt:

```sh
ssh -i ~/.ssh/id_ed25519 user@host
```

SSH paths are allowed at the external-directory boundary, while built-in
`read`, `grep`, `find`, `ls`, `write`, and `edit` tools deny `~/.ssh` access.
Bash asks for approval for `ssh ...` and `/usr/bin/ssh ...`; YOLO auto-approves
these requests, including `-o` options and `-i` identities. Other Bash commands
mentioning `.ssh` are denied. Direct file-tool access remains denied in either mode.
The launcher preserves `SSH_AUTH_SOCK` for existing agent-backed authentication.
The RTK extension leaves SSH commands unchanged so these rules can match;
`rtk ssh ...` does not match the SSH exception.

This is a convenience policy, not a hard key-disclosure boundary: arbitrary
code, extension tools, aliases, and SSH options can bypass these simple
command rules. Do not use YOLO for untrusted work. Pi's `auth.json` protection
remains cross-cutting; Pi itself can still use it for provider authentication.

## Temporary cleanup

Use one absolute path, without flags:

```sh
pi-tmp-rm /tmp/my-temporary-file
pi-tmp-rm /tmp/my-temporary-directory
```

The helper refuses paths outside `/tmp`, the temp root itself, parent
traversal, extra arguments, and symlinked parent directories. Directory
cleanup never follows symlinks; deleting a leaf symlink removes only the
link. On macOS, `/private/tmp` is accepted as the resolved `/tmp` location.
Pi's launcher sets `TMPDIR=/tmp` so new temporary work uses this location.
Raw `rm`, `rmdir`, `unlink`, common `find` deletion/exec forms, and `git clean`
remain denied. Do not add a permissive `rm /tmp/*` rule: the glob also matches
extra arguments and does not validate paths.

## Security boundary

These rules reduce accidental exposure; they are **not an OS sandbox**.
A recursive scan of an allowed directory is checked at its starting path,
not every descendant. Arbitrary programs, inline code, and extensions can
access files with your account's privileges, including credentials. YOLO
also approves the Bash fallback. Use trusted extensions, keep YOLO off for
untrusted work, run Pi from a project directory (not home), and use process
isolation for a hard credential or deletion boundary.

## State and configuration

Home Manager selects the published package in
[`home-manager/common/pi/default.nix`](../home-manager/common/pi/default.nix).

The overlay is validated with Pi 1.7.0 and permission-system 46.1.0 (as well as
Pi 0.85.1 / 32.1.0 and Pi 1.1.0 / 39.0.2). Versions 33–38 are not claimed
compatible with this overlay. Review its published peer constraints when
updating either dependency.

The package stores the toggle at `~/.pi/agent/yolo-state/<session-id>.json`.
The same session restores it after reload, restart, resume, or compaction;
a new session, fork, or subagent starts off. Turning it on in one session does
not enable it globally.

Neither `/yolo` nor its overlay writes the managed permission config or the
permission map (permission-system 45+ removed the global `yoloMode` key in
favor of in-memory `--auto-approve`). Home Manager activation does not reset the
separate session toggle.

## Troubleshooting

1. Run `/yolo on` and retry the operation.
2. Check the footer for `YOLO: ON`.
3. If an external path still prompts, restart Pi after Home Manager activation
   and try again.
4. Use `/permission-system show` to inspect the native policy.
5. If the footer says `YOLO: ERROR`, inspect the reported session state file
   manually. Invalid state triggers best-effort blocking and aborts; do not
   bypass the permission system to continue.

If a protected path or command is still blocked in YOLO mode, that is expected
when a `deny` rule matched it. Do not weaken the deny rule merely to make YOLO
work; check whether the path or command is intentionally protected.
