#!/bin/bash

# retry.sh - retry a command with exponential backoff
#
# Usage:
#   source retry.sh
#   retry 4 docker push ghcr.io/ctu-mrs/buildfarm2:image_name
#
#   Only the command name is printed on failure, never its arguments: they may
#   contain secrets (a token in a URL, a --password value).
#
#   A command that reads stdin must get it anew on every attempt, so put the
#   whole pipe in bash -c (single quotes, the variable has to be exported):
#   retry 4 bash -c 'echo "$PUSH_TOKEN" | docker login ghcr.io -u ctumrsbot --password-stdin'
#   `echo $PUSH_TOKEN | retry 4 docker login ...` feeds only the first attempt.
#
# Arguments:
#   $1       - max number of attempts
#   $2...$N  - command to execute

retry() {
  local max_attempts=$1
  shift
  local attempt=1
  local delay=1
  local exit_code

  while true; do
    "$@" && return 0
    exit_code=$?

    if (( attempt >= max_attempts )); then
      echo "retry: '$1' failed after $max_attempts attempts" >&2
      return "$exit_code"
    fi

    echo "retry: '$1' failed (attempt $attempt/$max_attempts), retrying in ${delay}s..." >&2
    sleep "$delay"
    (( attempt++ ))
    (( delay *= 2 ))
  done
}
