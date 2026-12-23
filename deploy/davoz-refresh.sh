#!/bin/sh
# Starts the "Publish site" workflow; GitHub's own hourly schedule often runs hours late.
# DAVOZ_GITHUB_TOKEN: fine-grained token for this repository only, permission Actions: read and write.
set -eu
: "${DAVOZ_GITHUB_TOKEN:?is not set}"
# The header goes in through stdin, so the token never shows up in the process list.
printf 'header = "Authorization: Bearer %s"\n' "$DAVOZ_GITHUB_TOKEN" |
  curl --config - --fail --silent --show-error --max-time 30 --retry 2 \
    -X POST -H 'Accept: application/vnd.github+json' -H 'X-GitHub-Api-Version: 2022-11-28' \
    -d '{"ref":"main"}' \
    https://api.github.com/repos/binkycode/davoz-zwevegem/actions/workflows/publish.yml/dispatches
