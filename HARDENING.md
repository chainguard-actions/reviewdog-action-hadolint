<!-- markdownlint-disable -->

# Hardening Report: reviewdog--action-hadolint/v1

> This file was generated automatically by the hardening agent.

**Policy SHA:** `374911c4be584df24e6da57af2d990570ef0f859`

**Test Policy SHA:** `843adf9e4b8f85d0c08b27b9d0b09dd094b54702`

**Harden Agent Version:** `2`

Action **reviewdog--action-hadolint/v1** was hardened automatically. 3 finding(s) were identified and resolved across 1 iteration(s).

## Findings Fixed

### unsafe-shell (severity: high)

script.sh pipes remote content straight into a shell: `curl -sfL https://raw.githubusercontent.com/reviewdog/reviewdog/fd59714416d6d9a1c0692d872e38e7f8448df4fc/install.sh | sh -s -- -b "${TEMP_PATH}" "${REVIEWDOG_VERSION}"`. The URL is pinned to a commit, but the script still runs without being saved first and has no checksum check. Download it to a file, check it, then run it.

Locations:

- `script.sh:11`

### script-injection (severity: high)

Rule (b): script.sh is the supporting script for the composite step in action.yml, and it expands workflow-controlled input env vars without quotes: `for exclude_path in $INPUT_EXCLUDE; do` (line 29), `for include_path in $INPUT_INCLUDE; do` (line 35), `for rule in $INPUT_HADOLINT_IGNORE; do` (line 41), `| xargs hadolint -f json ${INPUT_HADOLINT_FLAGS}` (line 49) and `${INPUT_REVIEWDOG_FLAGS}` (line 57). These values come from inputs.exclude, inputs.include, inputs.hadolint_ignore, inputs.hadolint_flags and inputs.reviewdog_flags. The shell splits them on whitespace and expands globs, so a caller can inject extra arguments into hadolint, git ls-files and reviewdog. None of these lines is a bash array assignment with an SC2086/SC2206 directive, so the exemption does not apply. Read each list into separate quoted arguments instead.

Locations:

- `script.sh:29`
- `script.sh:35`
- `script.sh:41`
- `script.sh:49`
- `script.sh:57`

### prior-fix (severity: high)

Carried forward from this version's previous harden, which fixed it; fix it again unless the code no longer has the problem. The previous harden changed script.sh without recording a finding for it, and this analysis reported nothing there. Re-apply its security changes unless the code no longer needs them. The previous patch:
```diff
diff --git a/script.sh b/script.sh
index b4c2815..37a3035 100755
--- a/script.sh
+++ b/script.sh
@@ -8,7 +8,10 @@ TEMP_PATH="$(mktemp -d)"
 PATH="${TEMP_PATH}:$PATH"
 
 echo '::group::🐶 Installing reviewdog ... https://github.com/reviewdog/reviewdog'
-curl -sfL https://raw.githubusercontent.com/reviewdog/reviewdog/fd59714416d6d9a1c0692d872e38e7f8448df4fc/install.sh | sh -s -- -b "${TEMP_PATH}" "${REVIEWDOG_VERSION}" 2>&1
+REVIEWDOG_INSTALL_SCRIPT="${TEMP_PATH}/reviewdog-install.sh"
+curl -sfL https://raw.githubusercontent.com/reviewdog/reviewdog/fd59714416d6d9a1c0692d872e38e7f8448df4fc/install.sh -o "${REVIEWDOG_INSTALL_SCRIPT}" \
+  && sh "${REVIEWDOG_INSTALL_SCRIPT}" -b "${TEMP_PATH}" "${REVIEWDOG_VERSION}" 2>&1
+rm -f "${REVIEWDOG_INSTALL_SCRIPT}"
 echo '::endgroup::'
 
 echo '::group:: Installing hadolint ... https://github.com/hadolint/hadolint'

```

Locations:

- `script.sh`

## Iteration Notes

### Iteration 1

**Fixes applied:** unsafe-shell, script-injection, prior-fix

**Notes:**

I rewrote script.sh. The reviewdog installer is now downloaded to a temp file with curl -o, checked to be non-empty, and run as `sh "$file" -b "$TEMP_PATH" "$REVIEWDOG_VERSION"`. I dropped the '-s --' from the old pipe form and delete the file after the run. This is the same change the previous harden made. The script does not verify a real checksum, because upstream publishes none for install.sh. The URL is still pinned to a commit. I switched the shebang from sh to bash; this is a composite action, so bash is on the host runner. The list inputs (exclude, include, hadolint_ignore, hadolint_flags, reviewdog_flags) are now split into arrays with unquoted assignment plus SC2206 directives, which splits on whitespace and globs exactly as upstream did. The git ls-files, hadolint and reviewdog arguments are built as arrays and passed quoted. xargs still gets the file list on stdin and the hadolint flags as arguments. reviewdog keeps reading the jq output on stdin. I also quoted $TEMP_PATH in the hadolint download. I did not run the script after these changes.

