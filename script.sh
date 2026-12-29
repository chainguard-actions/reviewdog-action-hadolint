#!/bin/bash

cd "${GITHUB_WORKSPACE}" || exit

TEMP_PATH="$(mktemp -d)"
PATH="${TEMP_PATH}:$PATH"

echo '::group::🐶 Installing reviewdog ... https://github.com/reviewdog/reviewdog'
REVIEWDOG_INSTALL_SCRIPT="${TEMP_PATH}/reviewdog-install.sh"
curl -sfL https://raw.githubusercontent.com/reviewdog/reviewdog/fd59714416d6d9a1c0692d872e38e7f8448df4fc/install.sh -o "${REVIEWDOG_INSTALL_SCRIPT}" \
  && [ -s "${REVIEWDOG_INSTALL_SCRIPT}" ] \
  && sh "${REVIEWDOG_INSTALL_SCRIPT}" -b "${TEMP_PATH}" "${REVIEWDOG_VERSION}" 2>&1
rm -f "${REVIEWDOG_INSTALL_SCRIPT}"
echo '::endgroup::'

echo '::group:: Installing hadolint ... https://github.com/hadolint/hadolint'
HADOLINT_FILE="hadolint-Linux-x86_64"

if [ "$RUNNER_ARCH" = "ARM64" ]; then
  HADOLINT_FILE="hadolint-Linux-arm64"
fi

wget -q "https://github.com/hadolint/hadolint/releases/download/$HADOLINT_VERSION/$HADOLINT_FILE" -O "$TEMP_PATH/hadolint" \
    && chmod +x "$TEMP_PATH/hadolint"
echo '::endgroup::'

export REVIEWDOG_GITHUB_API_TOKEN="${INPUT_GITHUB_TOKEN}"

# Split list inputs exactly as upstream's unquoted expansions did (whitespace split + glob),
# then pass each element as a separate quoted argument.
# shellcheck disable=SC2206
exclude_list=($INPUT_EXCLUDE)
# shellcheck disable=SC2206
include_list=($INPUT_INCLUDE)
# shellcheck disable=SC2206
ignore_rules=($INPUT_HADOLINT_IGNORE)
# shellcheck disable=SC2206
hadolint_flags=($INPUT_HADOLINT_FLAGS)
# shellcheck disable=SC2206
reviewdog_flags=($INPUT_REVIEWDOG_FLAGS)

EXCLUDES=()
for exclude_path in "${exclude_list[@]}"; do
  EXCLUDES+=("--exclude=!${exclude_path}")
done

INCLUDES=()
for include_path in "${include_list[@]}"; do
  INCLUDES+=("--exclude=${include_path}")
done

for rule in "${ignore_rules[@]}"; do
  hadolint_flags+=(--ignore "$rule")
done

echo '::group:: Running hadolint with reviewdog 🐶 ...'
git ls-files "${INCLUDES[@]}" --ignored --cached "${EXCLUDES[@]}" \
  | xargs hadolint -f json "${hadolint_flags[@]}" \
  | jq -f "${GITHUB_ACTION_PATH}/to-rdjson.jq" -c \
  | reviewdog -f="rdjson" \
    -name="${INPUT_TOOL_NAME}" \
    -reporter="${INPUT_REPORTER}" \
    -filter-mode="${INPUT_FILTER_MODE}" \
    -fail-level="${INPUT_FAIL_LEVEL}" \
    -fail-on-error="${INPUT_FAIL_ON_ERROR}" \
    -level="${INPUT_LEVEL}" \
    "${reviewdog_flags[@]}"
EXIT_CODE=$?
echo '::endgroup::'

exit $EXIT_CODE
