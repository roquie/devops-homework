#!/usr/bin/env bash
# Готовит серверы: шифрует диски с данными, настраивает SSH и firewall. Повторный запуск безопасен.
#   scripts/bootstrap-os.sh prod --check --diff --limit worker-3
set -euo pipefail
cd "$(dirname "$0")/../ansible"

env=${1:?укажите окружение: dev или prod}
ansible-galaxy collection install -r requirements.yml
ansible-playbook -i "inventory/$env" servers.yml "${@:2}"
