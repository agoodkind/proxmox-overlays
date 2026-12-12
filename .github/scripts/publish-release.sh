#!/usr/bin/env bash
# This script computes a next SemVer tag and publishes a GitHub Release that GitHub Actions runs on main for proxmox-overlays consumers.

set -euo pipefail

readonly INITIAL_TAG="v0.1.0"
readonly REQUIRED_REF="refs/heads/main"
readonly RELEASE_TITLE_PREFIX="proxmox-overlays"
readonly SEMVER_PATTERN='^v(0|[1-9][0-9]*)\.(0|[1-9][0-9]*)\.(0|[1-9][0-9]*)$'

fail() {
  local message="$1"
  printf 'publish-release: %s\n' "${message}" >&2
  exit 1
}

validate_environment() {
  if [[ -z "${TARGET_SHA:-}" ]]; then
    fail "TARGET_SHA is required."
  fi

  if ! git rev-parse --verify --quiet "${TARGET_SHA}^{commit}" >/dev/null; then
    fail "TARGET_SHA does not resolve to a commit: ${TARGET_SHA}."
  fi

  if [[ -z "${TARGET_REF:-}" ]]; then
    fail "TARGET_REF is required."
  fi

  if [[ "${TARGET_REF}" != "${REQUIRED_REF}" ]]; then
    fail "TARGET_REF must be ${REQUIRED_REF}, got ${TARGET_REF}."
  fi

  if [[ -z "${BUMP_LEVEL:-}" ]]; then
    fail "BUMP_LEVEL is required."
  fi

  if [[ "${BUMP_LEVEL}" != "patch" && "${BUMP_LEVEL}" != "minor" && "${BUMP_LEVEL}" != "major" ]]; then
    fail "BUMP_LEVEL must be patch, minor, or major, got ${BUMP_LEVEL}."
  fi

  if [[ -z "${GH_TOKEN:-}" ]]; then
    fail "GH_TOKEN is required."
  fi
}

find_existing_tag_on_target() {
  local raw_tags=""
  local tag=""

  raw_tags="$(git tag --points-at "${TARGET_SHA}" --list 'v*')"

  while IFS= read -r tag; do
    if [[ "${tag}" =~ ${SEMVER_PATTERN} ]]; then
      printf '%s\n' "${tag}"
      return 0
    fi
  done <<< "${raw_tags}"
}

compute_next_tag() {
  local raw_tags=""
  local found_tag="false"
  local best_major=0
  local best_minor=0
  local best_patch=0
  local tag=""
  local major=0
  local minor=0
  local patch=0
  local is_newer="false"

  raw_tags="$(git tag --list 'v*')"

  while IFS= read -r tag; do
    if [[ "${tag}" =~ ${SEMVER_PATTERN} ]]; then
      major="${BASH_REMATCH[1]}"
      minor="${BASH_REMATCH[2]}"
      patch="${BASH_REMATCH[3]}"
      is_newer="false"

      if [[ "${found_tag}" == "false" ]]; then
        is_newer="true"
      elif (( major > best_major )); then
        is_newer="true"
      elif (( major == best_major && minor > best_minor )); then
        is_newer="true"
      elif (( major == best_major && minor == best_minor && patch > best_patch )); then
        is_newer="true"
      fi

      if [[ "${is_newer}" == "true" ]]; then
        found_tag="true"
        best_major="${major}"
        best_minor="${minor}"
        best_patch="${patch}"
      fi
    fi
  done <<< "${raw_tags}"

  if [[ "${found_tag}" == "false" ]]; then
    if [[ "${BUMP_LEVEL}" == "major" ]]; then
      printf 'v1.0.0\n'
      return 0
    fi

    printf '%s\n' "${INITIAL_TAG}"
    return 0
  fi

  if [[ "${BUMP_LEVEL}" == "major" ]]; then
    printf 'v%d.0.0\n' "$((best_major + 1))"
    return 0
  fi

  if [[ "${BUMP_LEVEL}" == "minor" ]]; then
    printf 'v%d.%d.0\n' "${best_major}" "$((best_minor + 1))"
    return 0
  fi

  printf 'v%d.%d.%d\n' "${best_major}" "${best_minor}" "$((best_patch + 1))"
}

main() {
  local existing_tag=""
  local next_tag=""

  validate_environment

  if [[ "${BUMP_LEVEL}" == "patch" ]]; then
    existing_tag="$(find_existing_tag_on_target)"
    if [[ -n "${existing_tag}" ]]; then
      printf 'Commit %s already has release tag %s.\n' "${TARGET_SHA}" "${existing_tag}"
      return 0
    fi
  fi

  next_tag="$(compute_next_tag)"

  gh release create "${next_tag}" \
    --target "${TARGET_SHA}" \
    --title "${RELEASE_TITLE_PREFIX} ${next_tag}" \
    --generate-notes
}

main "$@"
