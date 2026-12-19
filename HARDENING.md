<!-- markdownlint-disable -->

# Hardening Report: reviewdog--action-hadolint/v1.58.0

> This file was generated automatically by the hardening agent.

**Policy SHA:** `374911c4be584df24e6da57af2d990570ef0f859`

**Test Policy SHA:** `843adf9e4b8f85d0c08b27b9d0b09dd094b54702`

**Harden Agent Version:** `2`

Action **reviewdog--action-hadolint/v1.58.0** was hardened automatically. 1 finding(s) were identified and resolved across 1 iteration(s).

## Findings Fixed

### unsafe-shell (severity: high)

script.sh (the supporting script run by the composite action's only step) pipes remote content straight into a shell: `curl -sfL https://raw.githubusercontent.com/reviewdog/reviewdog/fd59714416d6d9a1c0692d872e38e7f8448df4fc/install.sh | sh -s -- -b "${TEMP_PATH}" "${REVIEWDOG_VERSION}"`. The URL is pinned to a commit, but the script is still run as it streams in, without being saved to a file first. Download install.sh to a temporary file (ideally checking its checksum), then run it as a separate step.

Locations:

- `script.sh:11`

## Iteration Notes

### Iteration 1

**Fixes applied:** unsafe-shell

**Notes:**

script.sh: install.sh is now downloaded to a temporary file first, still from the same commit-pinned URL, and then run as a separate command: sh "$file" -b "$TEMP_PATH" "$REVIEWDOG_VERSION". I dropped the '-s --' from the old pipe form so the script receives its arguments in the same positions as before. The temp file is deleted afterwards. I did not add a checksum check, because I had no verified checksum to compare against. The commit-pinned URL means the file contents can't change. Nothing has been run or tested yet. I made no other changes, and the script still has no errexit, as upstream had it.

