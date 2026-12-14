# Changelog

## Unreleased

## 0.0.1 - 2026-12-14

### Documentation

- Added a repository overview and application summary table to `README.md`.
- Added `docs/versioning-repository.md` to document repository-level
  versioning and its relation to per-app versioning.
- Added app-specific changelog/versioning automation docs in
  `docs/versioning-per-app.md`.
- Added a dedicated native D-Bus section to `docs/scrobbler.md` covering
  connection setup, metadata mapping, retry/shutdown behavior, and runtime
  requirements.
- Added native D-Bus sequence and state diagrams to `docs/scrobbler.md`.
- Expanded [scrobbler docs](/home/ulf/data/audiotools-rs/docs/scrobbler.md) with
  runtime flow details and Mermaid sequence/state diagrams.
- Documented queue hardening settings and defaults.
- Added headless `systemd --user` deployment guidance for MPD, mpdris2,
  scrobbler, shairport-sync, snapserver, and snapclient, including
  lingering and package-update persistence notes.
