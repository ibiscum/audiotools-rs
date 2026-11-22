# stream-arbiter

`stream-arbiter` monitors Snapcast stream activity and switches managed groups
to the highest-priority active stream.

## Purpose

- Keep groups aligned to a preferred source order (for example `AirPlay` then
  `MPD`).
- Apply source selection automatically when stream activity changes.
- Optionally constrain management to specific Snapcast group IDs.
- Avoid rapid flapping with a minimum per-group switch interval.

## How selection works

On each poll cycle, the arbiter:

1. Calls `Server.GetStatus` from Snapcast JSON-RPC.
2. Resolves stream display names from stream URI query parameter `name`.
3. Chooses the first active stream that matches `ARBITER_STREAM_PRIORITY`.
4. If no priority stream is active, optionally uses `ARBITER_IDLE_STREAM`.
5. Switches each managed group with `Group.SetStream` when needed.

Streams with status `idle` or `disabled` are considered inactive.

## Run

From repository root:

```bash
cargo run -p stream-arbiter
```

Install binary:

```bash
cargo install --path stream-arbiter
```

## Install and run as a systemd service

### 1) Install the binary for system-wide use

Build/install with Cargo, then copy to `/usr/local/bin`:

```bash
cargo install --path stream-arbiter
sudo -A install -m 0755 ~/.cargo/bin/stream-arbiter /usr/local/bin/stream-arbiter
```

### 2) Create an environment file

Create [/etc/default/stream-arbiter](/etc/default/stream-arbiter):

```bash
sudo -A tee /etc/default/stream-arbiter >/dev/null <<'EOF'
RUST_LOG=info
SNAPCAST_JSONRPC_URL=http://127.0.0.1:1780/jsonrpc
ARBITER_STREAM_PRIORITY=AirPlay,MPD
ARBITER_POLL_SECS=2
ARBITER_MIN_SWITCH_SECS=5
# Optional:
# ARBITER_TARGET_GROUPS=room-a,room-b
# ARBITER_IDLE_STREAM=MPD
EOF
```

### 3) Create the systemd unit

Create [/etc/systemd/system/stream-arbiter.service](/etc/systemd/system/stream-arbiter.service):

```ini
[Unit]
Description=Snapcast stream arbiter
After=network-online.target snapserver.service
Wants=network-online.target

[Service]
Type=simple
EnvironmentFile=/etc/default/stream-arbiter
ExecStart=/usr/local/bin/stream-arbiter
Restart=on-failure
RestartSec=2

[Install]
WantedBy=multi-user.target
```

### 4) Enable and start

```bash
sudo -A systemctl daemon-reload
sudo -A systemctl enable --now stream-arbiter
```

### 5) Verify and troubleshoot

```bash
systemctl status stream-arbiter --no-pager
journalctl -u stream-arbiter -n 120 --no-pager
```

After changing [/etc/default/stream-arbiter](/etc/default/stream-arbiter), restart:

```bash
sudo -A systemctl restart stream-arbiter
```

## Configuration (environment variables)

- `SNAPCAST_JSONRPC_URL` (default: `http://127.0.0.1:1780/jsonrpc`)
- `ARBITER_STREAM_PRIORITY` (default: `AirPlay,MPD`)
- `ARBITER_POLL_SECS` (default: `2`)
- `ARBITER_MIN_SWITCH_SECS` (default: `5`)
- `ARBITER_TARGET_GROUPS` (optional comma-separated group IDs)
- `ARBITER_IDLE_STREAM` (optional stream name or stream ID fallback)

Examples:

```bash
SNAPCAST_JSONRPC_URL=http://127.0.0.1:1780/jsonrpc \
ARBITER_STREAM_PRIORITY=AirPlay,MPD \
ARBITER_POLL_SECS=2 \
ARBITER_MIN_SWITCH_SECS=5 \
cargo run -p stream-arbiter
```

Manage only specific groups:

```bash
ARBITER_TARGET_GROUPS=room-a,room-b cargo run -p stream-arbiter
```

## Logging

Uses standard Rust env_logger levels (`error`, `warn`, `info`, `debug`,
`trace`). Default log level is `info`.

```bash
RUST_LOG=debug cargo run -p stream-arbiter
RUST_LOG=trace cargo run -p stream-arbiter
```

## Failure behavior

- Invalid numeric env vars (for example `ARBITER_POLL_SECS=abc`) cause startup
  failure.
- Runtime Snapcast request errors are logged as warnings and retried on the
  next poll cycle.
- If no active priority stream is found and no idle fallback matches, the cycle
  performs no switch.

