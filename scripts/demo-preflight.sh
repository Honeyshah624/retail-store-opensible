#!/usr/bin/env bash
set -euo pipefail

repo_root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "${repo_root}"
failures=0

check_command() {
  if command -v "$1" >/dev/null 2>&1; then
    printf 'OK   command: %s\n' "$1"
  else
    printf 'MISS command: %s\n' "$1" >&2
    failures=$((failures + 1))
  fi
}

check_path() {
  if [[ -e "$1" ]]; then
    printf 'OK   path: %s\n' "$1"
  else
    printf 'MISS path: %s\n' "$1" >&2
    failures=$((failures + 1))
  fi
}

check_command docker
check_command git
check_path .env
check_path console/Dockerfile
check_path server/Dockerfile
check_path custom-worker/Dockerfile
check_path retail-store-pipeline.json
check_path retail-store-destroy-pipeline.json
check_path IaC/opentofu-eks/envs/retail-store-eks/main.tf
check_path playbooks/retail-store-deploy.yml
check_path retail-store-sample-app/src/app/helmfile.yaml

if command -v docker >/dev/null 2>&1 && [[ -f .env ]]; then
  if docker compose config --quiet; then
    printf 'OK   Docker Compose configuration\n'
  else
    printf 'FAIL Docker Compose configuration\n' >&2
    failures=$((failures + 1))
  fi
fi

if [[ ${failures} -ne 0 ]]; then
  printf '\nPreflight failed with %d issue(s). See docs/DEMO_GUIDE.md.\n' "${failures}" >&2
  exit 1
fi

printf '\nPreflight passed. The repository is ready for docker compose up.\n'
