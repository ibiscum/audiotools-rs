#!/usr/bin/env bash
set -euo pipefail

usage() {
  cat <<'EOF'
Usage:
  scripts/update-app-changelog.sh <app> [--unreleased]

Examples:
  scripts/update-app-changelog.sh scrobbler
  scripts/update-app-changelog.sh scrobbler --unreleased

Requirements:
  - git-cliff installed and available on PATH
  - per-app tags formatted as <app>-v<semver> (for example: scrobbler-v0.1.2)
EOF
}

if [[ "${1:-}" == "-h" || "${1:-}" == "--help" || $# -lt 1 || $# -gt 2 ]]; then
  usage
  exit $(( $# < 1 || $# > 2 ))
fi

app="$1"
mode="${2:-}"

if [[ -n "$mode" && "$mode" != "--unreleased" ]]; then
  echo "error: unknown option '$mode'" >&2
  usage
  exit 1
fi

repo_root="$(git rev-parse --show-toplevel)"
cd "$repo_root"

if [[ ! -x "$(command -v git-cliff || true)" ]]; then
  echo "error: git-cliff is required but was not found on PATH" >&2
  exit 1
fi

if [[ ! -f "$app/Cargo.toml" ]]; then
  echo "error: '$app' is not a workspace app directory (missing $app/Cargo.toml)" >&2
  exit 1
fi

tag_pattern="^${app}-v[0-9]+\\.[0-9]+\\.[0-9]+(-[0-9A-Za-z.-]+)?$"
output_file="$app/CHANGELOG.md"

args=(
  --config .cliff/cliff.toml
  --include-path "${app}/**/*"
  --tag-pattern "$tag_pattern"
  --output "$output_file"
)

if [[ "$mode" == "--unreleased" ]]; then
  args+=(--unreleased)
fi

git-cliff "${args[@]}"

echo "Updated $output_file for app '$app'."
