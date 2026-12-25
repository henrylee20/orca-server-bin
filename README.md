# orca-server-bin

Unofficial Arch Linux package for the [Orca headless server](https://orca.dev/docs/remote-servers).
It packages the upstream Linux x64 and arm64 archives with their bundled Node runtime, `orcad`
and `orca-ide`. The desktop application, a display server and a system Node installation are
unnecessary. The server-only distribution omits browser panes, dictation and the paired web client.

## Install

Install the Arch build tools, inspect the packaging files and build as your regular user.

```sh
sudo pacman -S --needed base-devel git
git clone https://github.com/henrylee20/orca-server-bin.git
cd orca-server-bin
makepkg -si
```

Pacman owns the program in `/opt/orca-server`, the `/usr/bin/orca-ide` launcher and the
`orca-server.service` user unit. Orca uses its own Linux profile under
`${XDG_CONFIG_HOME:-$HOME/.config}/orca`. Your repositories, worktrees, accounts and pairing
credentials belong to your user. Install and authenticate your coding agents on this host.

## Start the service

**The service listens on all IPv4 interfaces on TCP 6768.** It passes `--refuse-public` to
reject direct connections from public addresses. Allow access only from trusted networks.
Do not forward this port from the internet. For SSH-only access, change the bind address
before starting the service, as described below.

```sh
systemctl --user daemon-reload
systemctl --user enable --now orca-server.service
systemctl --user status orca-server.service
journalctl --user -u orca-server.service -f
```

To keep the service running after logout and start it at boot, check
`loginctl show-user "$USER" -p Linger` and run `loginctl enable-linger "$USER"` if needed.
Use this package's unit alone for the profile. Running `orca-ide serve service install`
would create a second user unit.

### Pair a desktop

As the user running the service, ask the running server for an access link. Replace the
example with an address reachable from the client. Never use `0.0.0.0` as the client address.

```sh
orca-ide pair --address 192.168.1.100
```

Paste the link in **Settings → Remote Orca Servers → Add server** on the client.
The service starts with `--no-pairing` to keep new pairing links out of the journal.
Treat each code or link like a password. Paired devices can operate terminals on the host.

### Pair Orca Mobile

For a direct LAN or tailnet connection, run `orca-ide pair --mobile --address 192.168.1.100`.
For [Orca Relay](https://orca.dev/docs/mobile), sign the server in and generate a Relay-enabled offer.

```sh
orca-ide auth login
orca-ide auth status
orca-ide pair --mobile --relay
```

Complete the sign-in in a browser and scan the resulting QR code in Orca Mobile.
Relay uses outbound HTTPS and WSS on port 443. Add `--address 192.168.1.100` to include
a LAN endpoint. Relay is a mobile pairing option. For a phone previously paired in
local-only mode, pair again using the Relay offer. Review and revoke unused grants with
`orca-ide pair devices` and `orca-ide pair revoke DEVICE_ID`.

## Change the listener

Use `systemctl --user edit orca-server.service` to override the command. For example,
an SSH tunnel can forward to a loopback listener.

```ini
[Service]
ExecStart=
ExecStart=/usr/bin/orca-ide serve --supervise --no-pairing --bind 127.0.0.1 --port 6768 --refuse-public
```

Restart with `systemctl --user restart orca-server.service`. From the client, run
`ssh -N -L 6768:127.0.0.1:6768 user@server` and use `orca-ide pair --address 127.0.0.1`
on the server. Check the actual listener with `ss -ltn 'sport = :6768'`.

## Upgrade or remove

For a package-managed upgrade, pull the reviewed changes, run `makepkg -si` and restart
the service. Upstream's supervisor also supports updates from paired clients on Linux x64.
Those updates can take precedence over the installed package. Use pacman for upgrades
if you want the active version to follow the package.

```sh
systemctl --user disable --now orca-server.service
sudo pacman -R orca-server-bin
systemctl --user daemon-reload
```

Removal leaves your user profile intact. Close any active terminal sessions separately.

## Maintenance

Run `./update.sh` on Arch with `curl`, `jq` and `makepkg` available. It checks the latest
stable release against the GitHub asset digests and upstream checksum list, then refreshes
`PKGBUILD` and `.SRCINFO` for both architectures. Review changes before building. If you
edit this README or the service unit, update their SHA-256 entries in `PKGBUILD` and run
`makepkg --printsrcinfo > .SRCINFO`.

GitHub Actions checks daily for upstream releases and opens a pull request for review.
The repository must allow Actions to create pull requests. Approve the build workflow
on bot-created pull requests when GitHub asks. CI builds and checks the x86_64 package.

Packaging files are MIT licensed. The package installs the upstream license from the archive.

### Reading the package checks

This package keeps the upstream binary distribution intact. `namcap` flags ELF files
under `/opt` and detects the Node shebang in the internal CLI script. The public launcher
executes that script with its bundled runtime. The native binaries retain the upstream
build flags and symbols. GTK and accessibility libraries are optional and used only
for desktop automation.
