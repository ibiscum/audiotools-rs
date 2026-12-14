# audiotools-rs

`audiotools-rs` provides command-line utilities for maintaining a local music
library, submitting playback data to Last.fm, and coordinating playback across
MPD, Shairport Sync/AirPlay, and Snapcast.

## Applications

| Application | Purpose |
|---|---|
| `maintain-album-art` | Audits embedded cover art and directory-level album artwork conventions for FLAC and MP3 libraries. |
| `scale-cover` | Validates and converts `folder.jpg` into a standardized 1000x1000 `front.jpg`. |
| `scrobbler` | Sends playback metadata and scrobbles from MPD or Shairport Sync/AirPlay to Last.fm. |
| `stream-arbiter` | Automatically selects the highest-priority active source for managed Snapcast groups. |
| `volume-arbiter` | Synchronizes Snapcast client volume with the active MPD or AirPlay source volume. |

## Table of Contents

- [Applications](#applications)
- [Install](#install)
- [Versioning](#versioning)
- [maintain-album-art](#maintain-album-art)
- [scale-cover](#scale-cover)
- [scrobbler](#scrobbler)
- [stream-arbiter](#stream-arbiter)
- [volume-arbiter](#volume-arbiter)

## Install

From the workspace root, install each application by path:

```bash
cargo install --path maintain-album-art
cargo install --path scale-cover
cargo install --path scrobbler
cargo install --path stream-arbiter
cargo install --path volume-arbiter
```

## Versioning

- Repository-level versioning policy:
  [docs/versioning-repository.md](docs/versioning-repository.md)
- Per-app versioning and changelog automation:
  [docs/versioning-per-app.md](docs/versioning-per-app.md)

## maintain-album-art

`maintain-album-art` scans a directory tree for `.flac` and `.mp3` files and reports whether each file contains embedded album art in its metadata.

See [docs/maintain-album-art.md](docs/maintain-album-art.md) for full usage,
checks, options, and output details.

Quick run:

```bash
cargo run -p maintain-album-art -- ~/Music
```

## scale-cover

`scale-cover` uses `folder.jpg` as the source image and produces `front.jpg`
as a standardized `1000x1000` JPEG. It rejects invalid JPEG input and images
smaller than `1000x1000`.

See [docs/scale-cover.md](docs/scale-cover.md) for full behavior, failure
conditions, and logging details.

Quick run (from a directory containing `folder.jpg`):

```bash
cargo run -p scale-cover
```

## scrobbler

See [docs/scrobbler.md](docs/scrobbler.md) for setup and service instructions.

## stream-arbiter

`stream-arbiter` watches Snapcast stream activity and switches selected groups
to the highest-priority active source.

See [docs/stream-arbiter.md](docs/stream-arbiter.md) for selection logic,
environment variables, failure behavior, and logging details.

Quick run:

```bash
cargo run -p stream-arbiter
```

## volume-arbiter

`volume-arbiter` bridges source volume to Snapcast client/group volume:
MPD volume is read directly from MPD, and AirPlay volume can be read from a
Shairport-updated file.

See [docs/volume-arbiter.md](docs/volume-arbiter.md) for source mapping rules,
environment variables, supported AirPlay file formats, and logging/failure
behavior.

Quick run:

```bash
cargo run -p volume-arbiter
```
