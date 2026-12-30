# Maintenance

## Validation and updates

`nix fmt` formats the repository's Nix files. `nix flake check --no-build`
evaluates all supported systems and checks. `nix flake check` builds both complete
systems and runs the formatting check without activating either machine. A
successful evaluation does not verify booting or graphical behavior.

```sh
nix flake update
nix flake check
sudo nixos-rebuild test --flake .#lythir
sudo nixos-rebuild switch --flake .#lythir
```

Use `socks` when targeting the laptop. Review the lockfile diff before activation.
The devenv harness uses its own lockfile and is updated separately.

## Build memory on Lythir

Lythir allows two local derivations at a time and requests 12 cores per build.
Builders can ignore the core limit, and neither setting caps memory. Concurrent
builds can increase memory pressure; reduce these limits if builds cause OOMs.
The host also enables zram swap at 50% of RAM and gives the Nix daemon a higher
kernel OOM score. Zram uses compressed RAM, not additional physical memory;
OOM scoring does not guarantee that a build is killed before the desktop.

The current system retains its old settings until activation. For the first
rebuild, use a stricter per-command limit:

```sh
sudo nixos-rebuild switch --flake .#lythir --max-jobs 1 --cores 4
```

After activation, check `swapon --show` and `nix config show` to confirm the
running settings. If memory pressure persists, consider disk-backed swap as a
slower additional buffer and inspect the failing build before setting a memory
limit; an overly low limit can cause builds to fail.

## Desktop and applications

Niri and GDM are selected by `roles/desktop.nix`. Full GNOME desktop sessions are
not enabled. Nautilus is installed explicitly; `network-browsing.nix` provides
GVfs/SMB discovery, while the Brother module provides printing and discovery.
The Niri module owns the shared GNOME/GTK portal defaults. Test screen sharing,
file dialogs, locking and application launchers in a logged-in session after
activation. UPower is explicitly enabled for battery reporting, and Socks keeps
power-profiles-daemon for laptop power controls. Noctalia preferences and Niri keybindings are Home Manager modules.

Creative/CAD packages are in `roles/creative.nix`; slicers in `roles/fabrication.nix`.
The video role installs only the NVIDIA-capable HandBrake wrapper, avoiding two
competing copies of the same executables. Its driver path remains usable on
non-NVIDIA hosts, but NVENC requires NVIDIA hardware and driver support.

Only Lythir imports `modules/nixos/development-network.nix`. Development ports
start closed on boot; open them temporarily when running a listener:

```sh
dev-ports open      # sudo starts the service: TCP 80, 443 and 8080, IPv4 and IPv6
dev-ports status    # inspect the service; inactive status returns a nonzero exit
dev-ports close     # sudo stops the service and removes its rules
```

The rules allow inbound traffic from any source while open. They are removed on
stop or reboot. An active service follows firewall restarts and reloads so state and rules
remain consistent. Socks has neither the command nor the development port rules.
The module explicitly requires the iptables firewall backend. This does not
launch web/Strata services; start the required listener separately.

Lythir's monitor EDID and 1.25 scaling live in `hosts/lythir/home.nix`. Shared Niri
configuration contains no monitor-specific output rule; add a Socks home module
if it needs a display override later.

## Veronica shares

`modules/home/veronica-shares.nix` mounts `smb://veronica/data` and
`smb://veronica/ivan` through GVfs at graphical login. It links `~/data` to the
data share, `~/media` to its `media` folder, and `~/shared` to the ivan share,
the files common to every machine (`smb://veronica/homes` opens the same folder).
The password comes from the login keyring: open each share once in Nautilus and
choose **Remember forever**. Each mount is tried five times; after connecting to
the home network later, start them by hand:

```sh
systemctl --user restart veronica-data veronica-ivan
```

## KiCad 3D viewer crash

Found on 2026-12-14 with KiCad 10.0.8: opening the 3D viewer, or exporting STEP,
on a board using the stock `SW_SPST_TL3342` model crashed KiCad. It is not a Wayland,
OpenGL or NVIDIA fault: `kicad-cli` crashes the same way without a display. The
segfault is in `Extrema_ExtCC::Perform` in OpenCASCADE 7.6.2, the version nixpkgs
pins for KiCad, while it reads the STEP file. The same version works when built with
GCC 15.3 and crashes when built with GCC 16.2. The underlying defect was not traced,
and no nixpkgs report was found.

`roles/creative.nix` builds that library with GCC 15 and puts it on the KiCad
wrapper's `LD_LIBRARY_PATH`. The library compiles locally when its inputs change
(about 8 minutes on Lythir); KiCad itself is not rebuilt.

After a nixpkgs update, test the unmodified package on an affected board. If this
exits cleanly instead of dumping core, remove the workaround:

```sh
nix shell --inputs-from . nixpkgs#kicad -c kicad-cli pcb export step \
  --subst-models -f -o /tmp/test.step ~/projects/maker/keyboard/pcb/left/left.kicad_pcb
```

For other KiCad crashes, `coredumpctl info` shows the stack: `libTK*` frames mean
OpenCASCADE and a 3D model, not graphics.

## Codex

`roles/development.nix` selects `modules/nixos/codex.nix`: the CLI comes from
[sadjow/codex-cli-nix](https://github.com/sadjow/codex-cli-nix), which repackages
OpenAI's prebuilt release binaries and checks for new versions hourly, and the desktop from
[ilysenko/codex-desktop-linux](https://github.com/ilysenko/codex-desktop-linux).
The desktop retains its version-matched bundled app-server.
`CODEX_OZONE_PLATFORM=auto` lets the pinned launcher choose Wayland when available.
Update the pins with `nix flake update codex-cli-nix codex-desktop-linux`, then
build both hosts.

## TMOG and local toolchains

Checked on 2026-11-14: TMOG was not found in the pinned nixpkgs package sources,
the current [nixpkgs TM namespace](https://github.com/NixOS/nixpkgs/tree/master/pkgs/by-name/tm),
or as an upstream-maintained Nix package. Its [official project](https://tmog.org/)
distributes Linux binaries; the [upstream feedback repository](https://github.com/PlummersSoftwareLLC/tmog-feedback)
is an issue tracker, not a Nix package source. A third-party personal NixOS config
found in search wraps an official AppImage, which does not establish a maintained
package suitable for adding as a dependency here.

The existing launcher is retained and expects
`~/.local/opt/tmog/tmog.AppImage`. Install it from the official site; this binary
is not downloaded or pinned by the system flake. Revisit when a reputable Nix
package is available. The launcher now derives the path from the user's home.

Development shell compatibility exports still refer to manually installed SDKs.
These are documented in the development profile and should migrate into the
respective projects as their requirements become clear. The obsolete apt-based
`pico_setup.sh` has been deleted; cloning Pico libraries remains available.

## Helper scripts and OneDrive

Personal helper scripts live in `users/ivan/scripts/` and are packaged by
`packages/helper-scripts.nix` using `writeShellApplication`. Build-time ShellCheck
and syntax checks run automatically, and the wrappers supply their runtime tools
such as rclone, rsync, git/SSH and mnamer. The development Home Manager profile
installs all five commands, retaining their `.sh` names. The three previously
managed `~/.local/bin` paths point to the packaged versions for compatibility.

`home-to-onedrive.sh` deliberately retains **bidirectional `rclone bisync`** because
OneDrive is updated by multiple applications and devices. Its filters and transfer
settings are unchanged. `immich-to-onedrive.sh` retains its media-only sync behavior;
it does not create a database dump. Backup and rename commands are available but
are never run by builds or activation.

## Scratch environment

[Workbench](../environments/workbench/README.md) is copied to
`~/projects/workbench`, with Python/venv/uv, Rust/Cargo and Go, plus common shell
and native build tools. Enter it with `cd ~/projects/workbench && devenv shell`.
Its own `devenv.lock` pins the toolchains. Real projects retain their own devenv
shells; Git worktrees stay under `~/worktrees`.

## Continuous integration

`.github/workflows/validate.yml` runs on main pushes, pull requests, and weekly.
It evaluates both supported hosts, checks formatting, builds the ShellCheck-checked
helper scripts, and asserts that GNOME stays off, monitor settings are host-specific,
and development ports are closed by default and controllable only on Lythir.
Actions are pinned to commit IDs and the workflow has read-only repository access.

Full builds remain available locally with `nix flake check`. To run both host
builds on GitHub, select **Run workflow** and enable **Build both complete systems**.
Those builds require substantially more runner time and disk than routine checks.
The workflow must be pushed to GitHub before it can run.
