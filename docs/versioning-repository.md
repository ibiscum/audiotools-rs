# Repository versioning policy

This document describes repository-level versioning in `audiotools-rs`, separate
from per-application crate versions.

## Scope

- **Repository versioning** describes the state of the whole repository (docs,
  configuration, workspace structure, and all applications together).
- **Application versioning** describes one crate/binary only (for example
  `scrobbler`).

## Current model in this repository

- The workspace root `Cargo.toml` has no shared workspace package version.
- Each application keeps its own crate version in its local `Cargo.toml`.
- The root `CHANGELOG.md` tracks repository-level changes.
- Per-app changelogs/tags are handled separately (see
  `docs/versioning-per-app.md`).

## Recommended repository versioning

Use repository tags to mark coherent repository snapshots:

- format: `repo-v<semver>` (for example `repo-v0.3.0`)
- apply when cross-cutting changes are relevant at repository level (for
  example docs/process updates, multi-app coordination updates, or release
  milestones)

Example:

```bash
git tag -a repo-v0.3.0 -m "repository release v0.3.0"
```

## Does this conflict with app versioning?

No. The two version tracks are independent:

- app tags: `<app>-v<semver>` (crate-specific)
- repo tags: `repo-v<semver>` (workspace/repository-specific)

As long as tag prefixes stay distinct, both can coexist without ambiguity.
