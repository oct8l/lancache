#!/usr/bin/env bash
set -euo pipefail

if [ "$#" -ne 1 ]; then
  echo "Usage: $0 <dockerfile>" >&2
  exit 2
fi

dockerfile="$1"
DNS_GO_BUILDER_IMAGE="golang:1.27.5-alpine@sha256:8a75a689dd0c842764e6df05ff6d8a06fd2c2824f3668352f747bef28e6b39fa"

# Match the stage alias and preserve any platform flag on its FROM line.
shopt -s nocasematch
stage_pattern='^([[:blank:]]*FROM[[:blank:]]+(--platform=[^[:space:]]+[[:blank:]]+)?)[^[:space:]]+([[:blank:]]+AS[[:blank:]]+builder-dnstool[[:space:]]*)$'
matches=0
while IFS= read -r line || [[ -n "${line}" ]]; do
  if [[ "${line}" =~ ${stage_pattern} ]]; then
    original="${line}"
    replacement="${BASH_REMATCH[1]}${DNS_GO_BUILDER_IMAGE}${BASH_REMATCH[3]}"
    ((matches += 1))
  fi
done < "${dockerfile}"

if [ "${matches}" -ne 1 ]; then
  echo "ERROR: expected exactly 1 builder-dnstool stage in ${dockerfile}, found ${matches}" >&2
  exit 1
fi

bash "$(dirname "${BASH_SOURCE[0]}")/pin-base-image.sh" "${dockerfile}" "${original}" "${replacement}"
