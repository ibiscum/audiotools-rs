# Per-app versioning and changelog automation

This workspace keeps versions per application in each app-local
`Cargo.toml` file.

Repository-level versioning (workspace/repo snapshots) is documented separately
in `docs/versioning-repository.md`.

To keep changelogs versioned per app automatically, use:

- per-app git tags: `<app>-v<semver>`
- path-filtered changelog generation via `git-cliff`

## What this gives you

- Independent release history for each app (for example `scrobbler` vs
  `stream-arbiter`)
- `CHANGELOG.md` files generated per app from commits that touched that app
  directory
- Version sections derived from per-app tags

## One-time setup

1. Install `git-cliff`:

   ```bash
   cargo install git-cliff
   ```

2. Use the included config:
   - [`.cliff/cliff.toml`](/opt/data/audiotools-rs/.cliff/cliff.toml)

3. Use the helper script:
   - [`scripts/update-app-changelog.sh`](/opt/data/audiotools-rs/scripts/update-app-changelog.sh)

## Update an app changelog

Generate full changelog (from tags + commit history) for one app:

```bash
scripts/update-app-changelog.sh scrobbler
```

Generate only an unreleased section:

```bash
scripts/update-app-changelog.sh scrobbler --unreleased
```

Output file:

- `<app>/CHANGELOG.md` (for example `scrobbler/CHANGELOG.md`)

## Tag format (required)

Use app-specific tags in this exact style:

```bash
git tag -a scrobbler-v0.1.3 -m "scrobbler v0.1.3"
git tag -a stream-arbiter-v0.1.1 -m "stream-arbiter v0.1.1"
```

Without these tags, generated changelog sections cannot be versioned per app.

## Suggested release flow per app

1. Update `<app>/Cargo.toml` version.
2. Commit changes.
3. Create `<app>-v<version>` tag.
4. Run `scripts/update-app-changelog.sh <app>`.
5. Commit generated `<app>/CHANGELOG.md`.

## Commit message recommendation

Use Conventional Commits (`feat:`, `fix:`, `docs:`, etc.) so generated
sections are grouped clearly.
