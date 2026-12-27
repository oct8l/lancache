#!/usr/bin/env bash
# Points a Dockerfile's "FROM ubuntu:<tag>" at Canonical's own registry
# (public.ecr.aws/ubuntu/ubuntu), keeping the tag upstream chose. Docker Hub's
# ubuntu image can lag Canonical's by weeks. `apt-get upgrade` closes that gap
# for dpkg packages, but not for files no package owns, such as
# /usr/bin/pebble, which only a rebuilt base image can patch.
set -euo pipefail

if [ "$#" -ne 1 ]; then
  echo "Usage: $0 <dockerfile>" >&2
  exit 2
fi

dockerfile="$1"
from_pattern='^FROM ubuntu:[^[:space:]]+$'

# grep returns 1 for zero matches; allow the count check below to report it.
matches=$(grep -c -E -- "${from_pattern}" "${dockerfile}") || {
  status=$?
  if [ "${status}" -ne 1 ]; then
    exit "${status}"
  fi
}

if [ "${matches}" -ne 1 ]; then
  echo "ERROR: expected exactly 1 'FROM ubuntu:<tag>' line in ${dockerfile}, found ${matches}" >&2
  exit 1
fi

original=$(grep -E -- "${from_pattern}" "${dockerfile}")
replacement="FROM public.ecr.aws/ubuntu/ubuntu:${original#FROM ubuntu:}"

bash "$(dirname "${BASH_SOURCE[0]}")/pin-base-image.sh" "${dockerfile}" "${original}" "${replacement}"
