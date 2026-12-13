# Changelog

## Unreleased

### scrobbler

- Renamed the workspace package and executable from `lastfm-scrobbler` to
  `scrobbler`; update Cargo commands and any service unit names/`ExecStart`
  paths when upgrading.
- Fixed MPD idle-session socket handling to avoid periodic reconnect churn from
  `WouldBlock`/`os error 11` when no player events are emitted.
- Switched scrobble delivery to direct-send-first behavior: tracks are sent to
  Last.fm immediately when eligible, with SQLite used as fallback only for
  retriable failures.
- Migrated Last.fm work to an async worker path with coalesced now-playing
  updates from sync input backends.
- Hardened queue durability/operations:
  - SQLite busy timeout
  - WAL mode for file-backed queue DB
  - bounded queue size and retention TTL
  - dead-letter queue for non-retriable, expired, overflow, and retry-exhausted
    items, plus dead-letter TTL purge
- Added regression tests for now-playing coalescing, queue persistence, and
  dead-letter/retention behavior.
- Added multi-source input arbitration with a new `LASTFM_INPUT_BACKEND=auto`
  mode:
  - runs dedicated workers for MPD (idle events) and Shairport backends
  - selects one active source at a time and switches on activity changes
  - avoids duplicate now-playing updates when sources report the same track
- Added optional Apple Music metadata profile filtering for DBus/MPRIS
  snapshots via `LASTFM_APPLE_MUSIC_PROFILE_ONLY=1`.
- Replaced `snam`/`snua` debug field logs with backend metadata snapshot logs
  on DBus/MPRIS paths, including track number when available.
- Reduced Apple Music profile-filter skip log spam on DBus/MPRIS workers by
  logging skip/resume transitions instead of every poll cycle.

### Documentation

- Added a repository overview and application summary table to `README.md`.
- Added app-specific changelog/versioning automation docs in
  `docs/versioning-per-app.md`.
- Expanded [scrobbler docs](/home/ulf/data/audiotools-rs/docs/scrobbler.md) with
  runtime flow details and Mermaid sequence/state diagrams.
- Documented queue hardening settings and defaults.
- Added headless `systemd --user` deployment guidance for MPD, mpdris2,
  scrobbler, shairport-sync, snapserver, and snapclient, including
  lingering and package-update persistence notes.
