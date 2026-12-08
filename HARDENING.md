<!-- markdownlint-disable -->

# Hardening Report: reviewdog--action-hadolint/v1.57.0

> This file was generated automatically by the hardening agent.

**Policy SHA:** `374911c4be584df24e6da57af2d990570ef0f859`

**Test Policy SHA:** `843adf9e4b8f85d0c08b27b9d0b09dd094b54702`

**Harden Agent Version:** `2`

Action **reviewdog--action-hadolint/v1.57.0** was hardened automatically. 1 finding(s) were identified and resolved across 1 iteration(s).

## Findings Fixed

### unsafe-shell (severity: high)

script.sh (the supporting script run by the composite step in action.yml) pipes downloaded content straight into a shell: `curl -sfL https://raw.githubusercontent.com/reviewdog/reviewdog/fd59714416d6d9a1c0692d872e38e7f8448df4fc/install.sh | sh -s -- -b "${TEMP_PATH}" "${REVIEWDOG_VERSION}"`. The URL is pinned to a commit, but the script runs as it streams in and nothing checks it first. Download install.sh to a file, check its checksum, then run it as a separate step.

Locations:

- `script.sh:11`

## Iteration Notes

### Iteration 1

**Fixes applied:** unsafe-shell

**Notes:**

script.sh: the reviewdog install.sh (pinned to commit fd59714) is now saved to a temp file, checked to be non-empty, run as a file with the same arguments (the '-s --' is dropped, so the script gets -b first), then deleted. Like upstream, a download failure doesn't stop the script. It only logs an error. No SHA-256 check was added because I had no way to get the real file's hash, and I won't make one up. The commit-pinned URL is still the integrity anchor.

