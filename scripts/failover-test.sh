#!/usr/bin/env bash
# Убивает primary PostgreSQL и проверяет, что подтверждённые строки не потерялись.
# Нужны хотя бы две копии базы, то есть prod. Запись остановится примерно на 20 секунд.
set -euo pipefail

sql() { kubectl -n db exec svc/pg-rw -c postgres -- psql -qtAX app -c "$1"; }
primary() { kubectl -n db get cluster pg -o jsonpath='{.status.currentPrimary}'; }
write() { id=$((id + 1)); sql "INSERT INTO public.failover_test VALUES ($id)" && acked+=("$id"); }

id=0 acked=() old=$(primary)
sql "DROP TABLE IF EXISTS public.failover_test; CREATE TABLE public.failover_test (id int PRIMARY KEY)"
for _ in {1..20}; do write; done

echo "Удаляю $old"
kubectl -n db delete pod "$old" --grace-period=0 --force
SECONDS=0
until [[ $(primary) != "$old" ]] && write; do
  ((SECONDS < 180)) || { echo "Запись не вернулась за 3 минуты"; exit 1; }
done 2>/dev/null
echo "Новый primary $(primary), запись вернулась через $SECONDS с"

kubectl -n db wait cluster/pg --for=condition=Ready --timeout=10m
found=$(sql "SELECT count(*) FROM public.failover_test WHERE id IN ($(IFS=,; echo "${acked[*]}"))")
echo "Подтверждено строк: ${#acked[@]}, найдено: $found"
[[ $found == "${#acked[@]}" ]]
