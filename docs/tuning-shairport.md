# tuning shairport sync for maximum practical quality (with rollback)

This runbook describes a safe migration from the current setup:

- Shairport Sync in classic mode
- `pipe` backend to Snapserver FIFO

to a higher-capability path:

- AirPlay 2-capable Shairport Sync runtime
- ALSA loopback transport into Snapserver (instead of FIFO from Shairport)

It also includes a full rollback plan.

> Important: this improves transport/runtime capability, but does **not**
> guarantee true per-track "source native" hi-res from Apple Music over AirPlay.

---

## 0) target architecture

```text
Apple Music sender
  -> Shairport Sync (AirPlay 2 mode, ALSA backend)
  -> ALSA loopback device (snd-aloop)
  -> Snapserver (alsa:// source)
  -> Snapclient(s)
```

This keeps Snapcast multiroom while removing Shairport's `pipe` transport.

---

## 1) preflight and backup

Run before any change:

```bash
sudo -A mkdir -p /root/backup-shairport-$(date +%F)
sudo -A cp -a /etc/shairport-sync.conf /root/backup-shairport-$(date +%F)/
sudo -A cp -a /etc/snapserver.conf /root/backup-shairport-$(date +%F)/
sudo -A cp -a /etc/systemd/system /root/backup-shairport-$(date +%F)/systemd-etc || true
sudo -A cp -a /usr/lib/systemd/system/shairport-sync.service /root/backup-shairport-$(date +%F)/ || true
sudo -A cp -a /usr/lib/systemd/system/snapserver.service /root/backup-shairport-$(date +%F)/ || true
```

Capture current live state:

```bash
systemctl status shairport-sync --no-pager
systemctl status snapserver --no-pager
systemctl status snapclient --no-pager
curl -s http://127.0.0.1:1780/jsonrpc \
  -H 'content-type: application/json' \
  -d '{"id":1,"jsonrpc":"2.0","method":"Server.GetStatus"}'
```

---

## 2) prerequisites for AirPlay 2

AirPlay 2 operation requires:

1. Shairport Sync built with AirPlay 2 support.
2. `nqptp` installed and running.

If distribution packages do not provide this combination, build from source.

### 2.1 build/install nqptp

```bash
sudo -A apt update
sudo -A apt install -y --no-install-recommends \
  git build-essential autoconf automake libtool pkg-config

cd /usr/local/src
sudo -A git clone https://github.com/mikebrady/nqptp.git
cd nqptp
sudo -A autoreconf -fi
sudo -A ./configure --with-systemd-startup
sudo -A make -j"$(nproc)"
sudo -A make install
sudo -A systemctl enable --now nqptp
systemctl status nqptp --no-pager
```

### 2.2 build/install shairport-sync with AirPlay 2 + ALSA

```bash
sudo -A apt install -y --no-install-recommends \
  xmltoman libssl-dev libavahi-client-dev libasound2-dev libsoxr-dev \
  libplist-dev libsodium-dev libglib2.0-dev libmosquitto-dev libpopt-dev

cd /usr/local/src
sudo -A git clone https://github.com/mikebrady/shairport-sync.git
cd shairport-sync
sudo -A autoreconf -fi
sudo -A ./configure \
  --sysconfdir=/etc \
  --with-airplay-2 \
  --with-alsa \
  --with-soxr \
  --with-avahi \
  --with-metadata \
  --with-systemd
sudo -A make -j"$(nproc)"
sudo -A make install
```

Verify binary capability:

```bash
/usr/local/bin/shairport-sync -V
/usr/local/bin/shairport-sync -h | grep -E "AirPlay 2|port 7000"
```

> If `make install` places the binary in `/usr/local/bin`, ensure your service
> `ExecStart` points to that path.

---

## 3) switch transport from shairport pipe -> alsa loopback

Using plain ALSA output from Shairport directly to hardware would bypass
Snapserver. To keep Snapcast distribution, use ALSA loopback.

### 3.1 enable ALSA loopback kernel module

Create:

`/etc/modules-load.d/snd-aloop.conf`

```conf
snd-aloop
```

Load now:

```bash
sudo -A modprobe snd-aloop
aplay -l
arecord -l
```

Look for `Loopback` card.

### 3.2 configure shairport-sync to ALSA loopback playback device

In `/etc/shairport-sync.conf`:

- set:
  - `general.output_backend = "alsa";`
- in `alsa` section:
  - `output_device = "hw:Loopback,0,0";` (adjust exact card name/index)
  - `output_format = "S24";` (or `auto`)
  - `output_rate = "auto";`

Restart:

```bash
sudo -A systemctl restart shairport-sync
systemctl status shairport-sync --no-pager
```

### 3.3 configure snapserver to read from loopback capture side

In `/etc/snapserver.conf`, change AirPlay source from `pipe:///tmp/snapfifo-airplay...`
to ALSA capture, e.g.:

```conf
[stream]
source = pipe:///tmp/snapfifo-mpd?name=MPD&mode=read&sampleformat=48000:24:2&codec=flac
source = alsa:///?name=AirPlay&device=hw:Loopback,1,0
```

Then:

```bash
sudo -A systemctl restart snapserver
systemctl status snapserver --no-pager
```

---

## 4) force AirPlay 2 advertisement and verify mode

In `/etc/shairport-sync.conf` `general` section, ensure AirPlay 2-style service:

- `port = 7000`
- optionally set:
  - `regtype = "_airplay._tcp";`

Restart:

```bash
sudo -A systemctl restart shairport-sync
```

Verify logs:

```bash
journalctl -u shairport-sync -n 120 --no-pager | grep -Ei "airplay 2|classic airplay|startup"
```

Expected: startup indicates AirPlay 2 mode, not classic mode.

---

## 5) quality verification checklist

While streaming from Apple Music:

```bash
curl -s http://127.0.0.1:1780/jsonrpc \
  -H 'content-type: application/json' \
  -d '{"id":1,"jsonrpc":"2.0","method":"Server.GetStatus"}'
```

Check:

- `AirPlay` stream is `playing`.
- Snapclient logs for negotiated stream format:

```bash
journalctl -u snapclient -n 120 --no-pager | grep -E "Codec:|Sampleformat:|stream:"
```

Also watch Shairport:

```bash
journalctl -u shairport-sync -n 200 --no-pager
```

Acceptance criteria:

1. Shairport stable in AirPlay 2 mode.
2. Snapserver AirPlay source stable from ALSA loopback.
3. No repeated reconnects/dropouts.
4. Negotiated format matches expected stream path.

---

## 6) rollback strategy (fast and complete)

If quality or stability is worse, rollback in this order.

### 6.1 immediate service rollback (no reboot)

1. Restore config backups:

```bash
sudo -A cp /root/backup-shairport-<DATE>/shairport-sync.conf /etc/shairport-sync.conf
sudo -A cp /root/backup-shairport-<DATE>/snapserver.conf /etc/snapserver.conf
```

2. Restart services:

```bash
sudo -A systemctl restart shairport-sync
sudo -A systemctl restart snapserver
sudo -A systemctl restart snapclient
```

3. Verify:

```bash
systemctl is-active shairport-sync snapserver snapclient
curl -s http://127.0.0.1:1780/jsonrpc \
  -H 'content-type: application/json' \
  -d '{"id":1,"jsonrpc":"2.0","method":"Server.GetStatus"}'
```

### 6.2 rollback binary/runtime to distro packages

If you installed from source:

```bash
sudo -A systemctl stop shairport-sync nqptp || true
sudo -A apt install --reinstall -y shairport-sync
sudo -A systemctl daemon-reload
sudo -A systemctl enable --now shairport-sync
sudo -A systemctl disable --now nqptp || true
```

### 6.3 remove loopback module if no longer needed

```bash
sudo -A rm -f /etc/modules-load.d/snd-aloop.conf
sudo -A modprobe -r snd-aloop || true
```

---

## 7) practical expectation setting

- AirPlay 2 migration can improve compatibility/latency behavior.
- It does **not** guarantee that Apple Music over AirPlay will always deliver
  true "highest source quality track format" end-to-end.
- Keep the MPD 48/24 path as your deterministic high-resolution path.
