#!/usr/bin/env bash
# Runs ephemeral GitHub Actions runners one after another. Started by the
# github-runner Nomad job as root; the runner itself runs as `runner`.
set -euo pipefail

: "${GITHUB_TOKEN:?set nomad/jobs/github-runner token}"
: "${RUNNER_REPO:?}" "${RUNNER_LABELS:?}" "${RUNNER_VERSION:?}" "${RUNNER_SHA256:?}" "${RUNNER_HOME:?}"

api() {
  curl -fsS \
    -H "Authorization: Bearer ${GITHUB_TOKEN}" \
    -H "Accept: application/vnd.github+json" \
    -H "X-GitHub-Api-Version: 2022-11-28" \
    "$@"
}

install_runner() {
  local stamp="${RUNNER_HOME}/.version"
  if [[ -f "${stamp}" && "$(cat "${stamp}")" == "${RUNNER_VERSION}" ]]; then
    return
  fi
  echo "installing actions runner ${RUNNER_VERSION}"
  local tmp
  tmp="$(mktemp -d)"
  curl -fsSL -o "${tmp}/runner.tar.gz" \
    "https://github.com/actions/runner/releases/download/v${RUNNER_VERSION}/actions-runner-linux-arm64-${RUNNER_VERSION}.tar.gz"
  echo "${RUNNER_SHA256}  ${tmp}/runner.tar.gz" | sha256sum -c -
  rm -rf "${RUNNER_HOME}"
  mkdir -p "${RUNNER_HOME}"
  tar -xzf "${tmp}/runner.tar.gz" -C "${RUNNER_HOME}"
  rm -rf "${tmp}"
  "${RUNNER_HOME}/bin/installdependencies.sh"
  echo "${RUNNER_VERSION}" > "${stamp}"
  chown -R runner:runner "${RUNNER_HOME}"
}

jit_config() {
  local name="$1"
  local body
  body="$(jq -n \
    --arg name "${name}" \
    --arg labels "${RUNNER_LABELS}" \
    '{name: $name, runner_group_id: 1, labels: ($labels | split(",")), work_folder: "_work"}')"
  api -X POST "https://api.github.com/repos/${RUNNER_REPO}/actions/runners/generate-jitconfig" \
    -d "${body}" | jq -er .encoded_jit_config
}

child=""
stop() {
  echo "stopping"
  [[ -n "${child}" ]] && kill -INT "${child}" 2>/dev/null || true
  wait || true
  exit 0
}
trap stop INT TERM

install_runner

while true; do
  # A clean slate for every job: no checkout or build output carries over.
  rm -rf "${RUNNER_HOME}/_work" "${RUNNER_HOME}/_diag"

  name="$(hostname)-$(date +%s)"
  if ! jit="$(jit_config "${name}")"; then
    echo "could not get a JIT config; retrying in 60s" >&2
    sleep 60
    continue
  fi

  echo "starting ephemeral runner ${name}"
  runuser -u runner -- env -i \
    HOME=/home/runner USER=runner LANG=C.UTF-8 \
    PATH=/home/runner/.cargo/bin:/usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin:/sbin:/bin \
    "${RUNNER_HOME}/run.sh" --jitconfig "${jit}" &
  child=$!
  wait "${child}" || echo "runner ${name} exited with $?"
  child=""
  sleep 2
done
