<!-- markdownlint-disable -->

# Hardening Report: reviewdog--action-hadolint/v1.60.0

> This file was generated automatically by the hardening agent.

**Policy SHA:** `374911c4be584df24e6da57af2d990570ef0f859`

**Test Policy SHA:** `843adf9e4b8f85d0c08b27b9d0b09dd094b54702`

**Harden Agent Version:** `2`

Action **reviewdog--action-hadolint/v1.60.0** was hardened automatically. 1 finding(s) were identified and resolved across 1 iteration(s).

## Findings Fixed

### unsafe-shell (severity: high)

script.sh (supporting script run by the composite action) pipes remote content straight into a shell: `curl -sfL https://raw.githubusercontent.com/reviewdog/reviewdog/fd59714416d6d9a1c0692d872e38e7f8448df4fc/install.sh | sh -s -- -b "${TEMP_PATH}" "${REVIEWDOG_VERSION}"`. The URL is pinned to a commit SHA, which lowers the risk, but the script still runs without being saved to a file first and checked. Fix: download install.sh to a temp file, verify it (for example with a checksum), then run it as a separate step.

Locations:

- `script.sh:11`

## Iteration Notes

### Iteration 1

**Fixes applied:** unsafe-shell

**Notes:**

script.sh no longer pipes the reviewdog installer into a shell. It now saves install.sh (from the same commit-pinned URL) to a temp file, stops if the download is empty, runs the file with `sh`, then deletes it. It passes upstream's arguments exactly (`-b "$TEMP_PATH" "$REVIEWDOG_VERSION"`), without the pipe form's `-s --`. There is no checksum check yet: I had no way to fetch the file and work out its hash here, so the only protection beyond the non-empty check is the commit-pinned URL. To add one, put that hash next to the URL and compare it with `sha256sum -c` before running the installer. I haven't run the updated script.

