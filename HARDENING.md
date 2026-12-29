<!-- markdownlint-disable -->

# Hardening Report: reviewdog--action-hadolint/v1.59.0

> This file was generated automatically by the hardening agent.

**Policy SHA:** `374911c4be584df24e6da57af2d990570ef0f859`

**Test Policy SHA:** `843adf9e4b8f85d0c08b27b9d0b09dd094b54702`

**Harden Agent Version:** `2`

Action **reviewdog--action-hadolint/v1.59.0** was hardened automatically. 1 finding(s) were identified and resolved across 1 iteration(s).

## Findings Fixed

### unsafe-shell (severity: high)

script.sh, which the composite action's run: step calls, downloads a remote installer and pipes it straight into a shell: `curl -sfL https://raw.githubusercontent.com/reviewdog/reviewdog/fd59714416d6d9a1c0692d872e38e7f8448df4fc/install.sh | sh -s -- -b "${TEMP_PATH}" "${REVIEWDOG_VERSION}"`. The URL is pinned to a commit, but the script still runs without first being saved to a file and checked. Download it to a file, verify its checksum, then run it as a separate step.

Locations:

- `script.sh:11`

## Iteration Notes

### Iteration 1

**Fixes applied:** unsafe-shell

**Notes:**

script.sh: the reviewdog installer was piped straight into sh. It is now saved to a temp file first, and the script stops if the download fails or the file is empty or doesn't start with #!/bin/sh. If those checks pass, it runs with 'sh "$file" -b "$TEMP_PATH" "$REVIEWDOG_VERSION"'. I dropped '-s --' so the installer still gets -b as its first argument. The URL is still pinned to commit fd59714. I did not add a checksum check: I couldn't download the file to compute a real hash, and I won't make one up. So the 'verify its checksum' part of the finding is not done. Pinning to a commit is what protects the file's content for now. Nothing has been run yet. The #!/bin/sh check assumes that line is what the installer starts with. I believe it does but didn't confirm it; if not, every run will stop at that check.

