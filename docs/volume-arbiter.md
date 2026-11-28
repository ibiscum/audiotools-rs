# volume-arbiter

`volume-arbiter` bridges source volume to Snapcast client volume for managed
groups.

## Purpose

- Keep Snapcast client volume synchronized to the active source volume.
- Read MPD volume directly from MPD (`status` command over TCP).
- Optionally read AirPlay volume from a file (for example written by external
  shairport hooks).
- Limit updates to selected groups and prevent update storms with per-client
  throttling.

## How mapping works

On each poll cycle, the arbiter:

1. Calls `Server.GetStatus` from Snapcast JSON-RPC.
2. Reads MPD volume (`0..100`) from `MPD_HOST:MPD_PORT`.
3. Optionally reads AirPlay volume from `AIRPLAY_VOLUME_FILE`.
4. For each managed group:
   - If group stream name matches `VOLUME_BRIDGE_MPD_STREAM`, use MPD volume.
   - If it matches `VOLUME_BRIDGE_AIRPLAY_STREAM`, use AirPlay volume.
5. Sets each client volume through `Client.SetVolume` when a change is needed.

Mute handling:

- Desired `0%` is sent as `{ muted: true, percent: 0 }`.
- Desired `>0%` is sent as `{ muted: false, percent: value }`.

## AirPlay file value formats

`AIRPLAY_VOLUME_FILE` supports:

- `0..100` percent values
- dB values from `-30..0` mapped linearly to `0..100%`
- values `<= -144` mapped to `0%` (mute)

File freshness is enforced by `AIRPLAY_VOLUME_MAX_AGE_SECS`.

## Run

From repository root:

```bash
cargo run -p volume-arbiter
```

Install binary:

```bash
cargo install --path volume-arbiter
```

## Install and run as a systemd service

### 1) Install the binary for system-wide use

Build/install with Cargo, then copy to `/usr/local/bin`:

```bash
cargo install --path volume-arbiter
sudo -A install -m 0755 ~/.cargo/bin/volume-arbiter /usr/local/bin/volume-arbiter
```

### 2) Create an environment file

Create [/etc/default/volume-arbiter](/etc/default/volume-arbiter):

```bash
sudo -A tee /etc/default/volume-arbiter >/dev/null <<'EOF'
RUST_LOG=info
SNAPCAST_JSONRPC_URL=http://127.0.0.1:1780/jsonrpc
VOLUME_BRIDGE_POLL_SECS=2
VOLUME_BRIDGE_MIN_UPDATE_SECS=1
VOLUME_BRIDGE_MPD_STREAM=MPD
VOLUME_BRIDGE_AIRPLAY_STREAM=AirPlay
MPD_HOST=127.0.0.1
MPD_PORT=6600
# Optional:
# VOLUME_BRIDGE_TARGET_GROUPS=room-a,room-b
# AIRPLAY_VOLUME_FILE=/tmp/airplay-volume
# AIRPLAY_VOLUME_MAX_AGE_SECS=20
EOF
```

### 3) Create the systemd unit

Create [/etc/systemd/system/volume-arbiter.service](/etc/systemd/system/volume-arbiter.service):

```ini
[Unit]
Description=Snapcast volume bridge arbiter
After=network-online.target snapserver.service mpd.service
Wants=network-online.target

[Service]
Type=simple
EnvironmentFile=/etc/default/volume-arbiter
ExecStart=/usr/local/bin/volume-arbiter
Restart=on-failure
RestartSec=2

[Install]
WantedBy=multi-user.target
```

### 4) Enable and start

```bash
sudo -A systemctl daemon-reload
sudo -A systemctl enable --now volume-arbiter
```

### 5) Verify and troubleshoot

```bash
systemctl status volume-arbiter --no-pager
journalctl -u volume-arbiter -n 120 --no-pager
```

After changing [/etc/default/volume-arbiter](/etc/default/volume-arbiter), restart:

```bash
sudo -A systemctl restart volume-arbiter
```

## Configuration (environment variables)

- `SNAPCAST_JSONRPC_URL` (default: `http://127.0.0.1:1780/jsonrpc`)
- `VOLUME_BRIDGE_POLL_SECS` (default: `2`)
- `VOLUME_BRIDGE_MIN_UPDATE_SECS` (default: `1`)
- `VOLUME_BRIDGE_TARGET_GROUPS` (optional comma-separated group IDs)
- `VOLUME_BRIDGE_MPD_STREAM` (default: `MPD`)
- `VOLUME_BRIDGE_AIRPLAY_STREAM` (default: `AirPlay`)
- `MPD_HOST` (default: `127.0.0.1`)
- `MPD_PORT` (default: `6600`)
- `AIRPLAY_VOLUME_FILE` (optional)
- `AIRPLAY_VOLUME_MAX_AGE_SECS` (default: `20`)

Example with MPD-only bridge:

```bash
VOLUME_BRIDGE_MPD_STREAM=MPD \
MPD_HOST=127.0.0.1 \
MPD_PORT=6600 \
cargo run -p volume-arbiter
```

Example with AirPlay file input:

```bash
AIRPLAY_VOLUME_FILE=/tmp/airplay-volume \
AIRPLAY_VOLUME_MAX_AGE_SECS=20 \
cargo run -p volume-arbiter
```

## Logging

Uses standard Rust env_logger levels (`error`, `warn`, `info`, `debug`,
`trace`). Default log level is `info`.

```bash
RUST_LOG=debug cargo run -p volume-arbiter
RUST_LOG=trace cargo run -p volume-arbiter
```

## Failure behavior

- Invalid env var parsing (for example non-numeric `MPD_PORT`) causes startup
  failure.
- Snapcast, MPD, or AirPlay file read errors are logged as warnings and retried
  on later cycles.
- Unknown stream names or missing source volume skip updates for that group in
  the current cycle.

