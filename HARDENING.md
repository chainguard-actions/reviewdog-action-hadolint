<!-- markdownlint-disable -->

# Hardening Report: reviewdog--action-hadolint/v1

> This file was generated automatically by the hardening agent.

**Policy SHA:** `374911c4be584df24e6da57af2d990570ef0f859`

**Test Policy SHA:** `843adf9e4b8f85d0c08b27b9d0b09dd094b54702`

**Harden Agent Version:** `2`

Action **reviewdog--action-hadolint/v1** was hardened automatically. 3 finding(s) were identified and resolved across 1 iteration(s).

## Findings Fixed

### unsafe-shell (severity: high)

script.sh, which the composite action's run step calls, downloads a remote installer and pipes it straight into a shell: `curl -sfL https://raw.githubusercontent.com/reviewdog/reviewdog/fd59714416d6d9a1c0692d872e38e7f8448df4fc/install.sh | sh -s -- -b "${TEMP_PATH}" "${REVIEWDOG_VERSION}"`. The URL is pinned to a commit, but the script runs without first being saved to a file and checked. Download it to a file, verify its checksum, then run it.

Locations:

- `script.sh:11`

### script-injection (severity: high)

Carried forward from this version's previous harden, which fixed it; fix it again unless the code no longer has the problem. Rule (b): script.sh is the supporting script for the composite step in action.yml, and it expands workflow-controlled input env vars without quotes: `for exclude_path in $INPUT_EXCLUDE; do` (line 29), `for include_path in $INPUT_INCLUDE; do` (line 35), `for rule in $INPUT_HADOLINT_IGNORE; do` (line 41), `| xargs hadolint -f json ${INPUT_HADOLINT_FLAGS}` (line 49) and `${INPUT_REVIEWDOG_FLAGS}` (line 57). These values come from inputs.exclude, inputs.include, inputs.hadolint_ignore, inputs.hadolint_flags and inputs.reviewdog_flags. The shell splits them on whitespace and expands globs, so a caller can inject extra arguments into hadolint, git ls-files and reviewdog. None of these lines is a bash array assignment with an SC2086/SC2206 directive, so the exemption does not apply. Read each list into separate quoted arguments instead.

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
index b4c2815..125e766 100755
--- a/script.sh
+++ b/script.sh
@@ -1,6 +1,4 @@
-#!/bin/sh
-
-# shellcheck disable=SC2086,SC2089,SC2090
+#!/bin/bash
 
 cd "${GITHUB_WORKSPACE}" || exit
 
@@ -8,7 +6,11 @@ TEMP_PATH="$(mktemp -d)"
 PATH="${TEMP_PATH}:$PATH"
 
 echo '::group::🐶 Installing reviewdog ... https://github.com/reviewdog/reviewdog'
-curl -sfL https://raw.githubusercontent.com/reviewdog/reviewdog/fd59714416d6d9a1c0692d872e38e7f8448df4fc/install.sh | sh -s -- -b "${TEMP_PATH}" "${REVIEWDOG_VERSION}" 2>&1
+REVIEWDOG_INSTALL_SCRIPT="${TEMP_PATH}/reviewdog-install.sh"
+curl -sfL https://raw.githubusercontent.com/reviewdog/reviewdog/fd59714416d6d9a1c0692d872e38e7f8448df4fc/install.sh -o "${REVIEWDOG_INSTALL_SCRIPT}" \
+  && [ -s "${REVIEWDOG_INSTALL_SCRIPT}" ] \
+  && sh "${REVIEWDOG_INSTALL_SCRIPT}" -b "${TEMP_PATH}" "${REVIEWDOG_VERSION}" 2>&1
+rm -f "${REVIEWDOG_INSTALL_SCRIPT}"
 echo '::endgroup::'
 
 echo '::group:: Installing hadolint ... https://github.com/hadolint/hadolint'
@@ -18,34 +20,42 @@ if [ "$RUNNER_ARCH" = "ARM64" ]; then
   HADOLINT_FILE="hadolint-Linux-arm64"
 fi
 
-wget -q "https://github.com/hadolint/hadolint/releases/download/$HADOLINT_VERSION/$HADOLINT_FILE" -O $TEMP_PATH/hadolint \
-    && chmod +x $TEMP_PATH/hadolint
+wget -q "https://github.com/hadolint/hadolint/releases/download/$HADOLINT_VERSION/$HADOLINT_FILE" -O "$TEMP_PATH/hadolint" \
+    && chmod +x "$TEMP_PATH/hadolint"
 echo '::endgroup::'
 
 export REVIEWDOG_GITHUB_API_TOKEN="${INPUT_GITHUB_TOKEN}"
 
-EXCLUDES=""
-for exclude_path in $INPUT_EXCLUDE; do
-  set -- --exclude="!${exclude_path}"
-  EXCLUDES="$EXCLUDES $*"
-done
+# Split list inputs exactly as upstream's unquoted expansions did (whitespace split + glob),
+# then pass each element as a separate quoted argument.
+# shellcheck disable=SC2206
+exclude_list=($INPUT_EXCLUDE)
+# shellcheck disable=SC2206
+include_list=($INPUT_INCLUDE)
+# shellcheck disable=SC2206
+ignore_rules=($INPUT_HADOLINT_IGNORE)
+# shellcheck disable=SC2206
+hadolint_flags=($INPUT_HADOLINT_FLAGS)
+# shellcheck disable=SC2206
+reviewdog_flags=($INPUT_REVIEWDOG_FLAGS)
 
-INCLUDES=""
-for include_path in $INPUT_INCLUDE; do
-  set -- --exclude="${include_path}"
-  INCLUDES="$INCLUDES $*"
+EXCLUDES=()
+for exclude_path in "${exclude_list[@]}"; do
+  EXCLUDES+=("--exclude=!${exclude_path}")
 done
 
-IGNORE_LIST=""
-for rule in $INPUT_HADOLINT_IGNORE; do
-  IGNORE_LIST="$IGNORE_LIST --ignore $rule"
+INCLUDES=()
+for include_path in "${include_list[@]}"; do
+  INCLUDES+=("--exclude=${include_path}")
 done
 
-INPUT_HADOLINT_FLAGS="$INPUT_HADOLINT_FLAGS $IGNORE_LIST"
+for rule in "${ignore_rules[@]}"; do
+  hadolint_flags+=(--ignore "$rule")
+done
 
 echo '::group:: Running hadolint with reviewdog 🐶 ...'
-git ls-files ${INCLUDES} --ignored --cached ${EXCLUDES} \
-  | xargs hadolint -f json ${INPUT_HADOLINT_FLAGS} \
+git ls-files "${INCLUDES[@]}" --ignored --cached "${EXCLUDES[@]}" \
+  | xargs hadolint -f json "${hadolint_flags[@]}" \
   | jq -f "${GITHUB_ACTION_PATH}/to-rdjson.jq" -c \
   | reviewdog -f="rdjson" \
     -name="${INPUT_TOOL_NAME}" \
@@ -54,7 +64,7 @@ git ls-files ${INCLUDES} --ignored --cached ${EXCLUDES} \
     -fail-level="${INPUT_FAIL_LEVEL}" \
     -fail-on-error="${INPUT_FAIL_ON_ERROR}" \
     -level="${INPUT_LEVEL}" \
-    ${INPUT_REVIEWDOG_FLAGS}
+    "${reviewdog_flags[@]}"
 EXIT_CODE=$?
 echo '::endgroup::'
 

```

Locations:

- `script.sh`

## Iteration Notes

### Iteration 1

**Fixes applied:** unsafe-shell, script-injection, prior-fix

**Notes:**

I re-applied the previous harden to script.sh. One gap remains: the checksum check the unsafe-shell finding asked for is not in. I couldn't fetch the pinned install.sh to get its sha256, so the script only checks that the downloaded file isn't empty before running it. Nothing was run or tested.

Changes in script.sh:
- **reviewdog installer:** it is now saved to a temp file with curl -o, checked for being non-empty, then run with `sh "$file" -b "$TEMP_PATH" "$REVIEWDOG_VERSION"`. The '-s --' from the old pipe form is gone, and the temp file is deleted afterwards.
- **List inputs:** exclude, include, hadolint_ignore, hadolint_flags and reviewdog_flags are each read into a bash array with an unquoted assignment (SC2206 directive). That splits on whitespace and expands globs exactly as upstream's unquoted `$VAR` did. Each element is then passed as its own quoted argument (`"${arr[@]}"`), including the --exclude and --ignore flags the script builds.
- **Other quoting:** the hadolint download path is now quoted.
- **Shebang:** changed to `#!/bin/bash`, which the arrays need. action.yml runs the script directly as an executable, so the shebang decides the interpreter, and GitHub-hosted Linux runners have bash. The broad shellcheck disable line is removed.

action.yml is unchanged: it already passes every input through env:.

