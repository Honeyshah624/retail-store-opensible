#!/usr/bin/env bash
set -euo pipefail

repo_root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
api_url="${OPENSIBLE_API_URL:-http://localhost:5000}"
token="${OPENSIBLE_API_TOKEN:-}"
project_id="${OPENSIBLE_PROJECT_ID:-}"

if [[ -z "${token}" || -z "${project_id}" ]]; then
  echo "Set OPENSIBLE_API_TOKEN and OPENSIBLE_PROJECT_ID before running this script." >&2
  exit 1
fi

for command_name in curl jq; do
  command -v "${command_name}" >/dev/null 2>&1 || {
    echo "${command_name} is required" >&2
    exit 1
  }
done

existing="$(curl --fail --silent --show-error \
  -H "Authorization: Bearer ${token}" \
  -H "X-Project-Id: ${project_id}" \
  "${api_url}/api/cicd/pipelines")"

for pipeline_file in retail-store-pipeline.json retail-store-destroy-pipeline.json; do
  pipeline_name="$(jq -r '.name' "${repo_root}/${pipeline_file}")"
  if jq -e --arg name "${pipeline_name}" '.pipelines[]? | select(.name == $name)' \
    >/dev/null <<<"${existing}"; then
    echo "SKIP ${pipeline_name} already exists"
    continue
  fi

  curl --fail --silent --show-error \
    -X POST \
    -H "Authorization: Bearer ${token}" \
    -H "X-Project-Id: ${project_id}" \
    -H "Content-Type: application/json" \
    --data-binary "@${repo_root}/${pipeline_file}" \
    "${api_url}/api/cicd/pipelines" | jq .
  echo "IMPORTED ${pipeline_name}"
done
