#!/usr/bin/env bash
# Восстанавливает бэкап в отдельный кластер pg-restore и ищет в нём строку, записанную перед стартом.
set -euo pipefail
cd "$(dirname "$0")/../gitops/apps/postgres"

sql() { kubectl -n db exec "svc/$1-rw" -c postgres -- psql -qtAX app -c "$2"; }
trap 'kubectl delete -f restore.yaml --ignore-not-found' EXIT

marker=$(date +%s)
sql pg "CREATE TABLE IF NOT EXISTS public.restore_test (id bigint PRIMARY KEY); INSERT INTO public.restore_test VALUES ($marker)"
wal=$(sql pg "SELECT pg_walfile_name(pg_switch_wal())")
until [[ $(sql pg "SELECT last_archived_wal >= '$wal' FROM pg_stat_archiver") == t ]]; do sleep 2; done

SECONDS=0
kubectl apply -f restore.yaml
kubectl -n db wait cluster/pg-restore --for=condition=Ready --timeout=1h
[[ $(sql pg-restore "SELECT max(id) FROM public.restore_test") == "$marker" ]]
echo "Бэкап восстановлен за $SECONDS с, последняя строка на месте"
