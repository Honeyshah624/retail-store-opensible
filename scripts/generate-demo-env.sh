#!/usr/bin/env bash
set -euo pipefail

repo_root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
env_file="${repo_root}/.env"

if [[ -e "${env_file}" ]]; then
  echo "Refusing to overwrite existing ${env_file}" >&2
  exit 1
fi

command -v openssl >/dev/null 2>&1 || {
  echo "openssl is required to generate demo secrets" >&2
  exit 1
}

umask 077
user_home="$(getent passwd "$(id -u)" | cut -d: -f6)"
if [[ -z "${user_home}" ]]; then
  echo "Unable to determine the current user's home directory" >&2
  exit 1
fi

sed \
  -e "s|replace-with-jwt-random-64-character-value|$(openssl rand -hex 32)|" \
  -e "s|replace-with-internal-random-64-character-value|$(openssl rand -hex 32)|" \
  -e "s|replace-with-encryption-random-64-character-value|$(openssl rand -hex 32)|" \
  -e "s|replace-with-registration-random-64-character-value|$(openssl rand -hex 32)|" \
  -e "s|replace-with-absolute-aws-config-directory|${user_home}/.aws|" \
  -e "s|replace-with-absolute-kube-config-directory|${user_home}/.kube|" \
  -e "s|VAULT_SERVER_SECRET=|VAULT_SERVER_SECRET=$(openssl rand -hex 32)|" \
  "${repo_root}/.env.example" > "${env_file}"
chmod 600 "${env_file}"

echo "Created ${env_file} with permissions 600."
echo "The initial admin password will be printed once in the server logs."
