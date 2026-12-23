# Отказоустойчивое веб-приложение с PostgreSQL на своих серверах

Репозиторий описывает площадку: кластер Kubernetes из шести серверов в двух стойках, сервер бэкапов и удалённую площадку. Приложение — заглушка `podinfo`: она отвечает на порту 8080 по `/healthz` и `/readyz`.

| Требование | Чем закрыто |
|---|---|
| Сервис не падает при потере одного сервера | 3 control-plane, 3 воркера, копии подов на разных серверах, автоматическое переключение PostgreSQL |
| При потере сервера данные не теряются | Синхронная реплика: `COMMIT` ждёт её подтверждения |
| При потере ЦОД теряется не больше 15 минут | WAL уходит в архив раз в 5 минут, на удалённую площадку — раз в минуту |
| Персональные данные, без публичных облаков | Свои серверы, TLS, шифрование дисков. Бэкап шифруется до отправки на площадку |

Адреса и имена серверов в коде — пример. На реальных серверах код не запускали. Что проверено и с каким результатом: [docs/test-report.md](docs/test-report.md). Почему сделано так: [decisions.md](decisions.md). Действия при авариях: [failures.md](failures.md).

## Схема

```mermaid
flowchart TB
  user([Пользователь]) -->|HTTPS| vip[Внешний адрес MetalLB]
  admin([Администратор]) -->|VPN| maas[MAAS и git]

  subgraph dc[Основной ЦОД]
    subgraph rackA[Стойка A]
      cp1[cp-1]
      cp2[cp-2]
      w1["worker-1<br>Envoy, app, PG primary"]
      w2["worker-2<br>Envoy, app, PG replica"]
    end
    subgraph rackB[Стойка B]
      cp3[cp-3]
      w3["worker-3<br>app, PG replica"]
      backup["Сервер бэкапов<br>S3"]
    end
    bmc[("Сеть BMC<br>отдельный VLAN")]
  end

  subgraph remote[Удалённая площадка]
    offsite["S3 с Object Lock<br>только шифротекст"]
  end

  vip --> w1 & w2
  w1 <-->|синхронная репликация, TLS| w2
  w1 <-->|синхронная репликация, TLS| w3
  w1 -->|WAL и бэкапы, TLS| backup
  backup -->|"CronJob: шифрование и копия раз в минуту"| offsite
  maas --> bmc
  bmc -.-> rackA & rackB
```

## Кто за что отвечает

| Инструмент | Что делает | Где лежит |
|---|---|---|
| Terraform и MAAS | Сети, резерв адресов, ОС на серверах, бакеты S3 | `terraform/` |
| Ansible | Шифрование дисков, SSH, firewall, S3 на сервере бэкапов и на площадке | `ansible/servers.yml`, `ansible/s3.yml` |
| Kubespray | Kubernetes, etcd, Calico, `kube-vip`, CoreDNS, локальные диски | `ansible/inventory/*/group_vars/k8s_cluster.yml` |
| Flux CD | Всё внутри кластера: контроллеры, секреты, права, политики, алерты, база, приложение | `gitops/` |
| CloudNativePG | PostgreSQL: репликация, переключение, роли, бэкапы. Описан ресурсами оператора, без чарта | `gitops/apps/postgres` |
| Helm | Чарт приложения | `helm/app` |

Окружений два: `dev` и `prod`. В `dev` один control-plane, один экземпляр PostgreSQL и нет удалённой площадки.

## Развёртывание

Что нужно заранее:

- MAAS видит серверы основного ЦОД, у каждого указана стойка. На сервере площадки стоит Ubuntu 24.04.
- Внутренний DNS знает имена `*.example.internal`.
- На рабочем месте есть `terraform` 1.11+, `kubectl`, `flux`, `sops`, `aws` и пакеты из `ansible/requirements.txt`.
- Ключ age лежит в файле, путь к нему записан в `SOPS_AGE_KEY_FILE`.

1. Поставьте S3 на удалённой площадке и создайте бакет для state. Он хранится там, чтобы пережить потерю ЦОД.

   ```bash
   cd ansible
   ansible-galaxy collection install -r requirements.yml
   ansible-playbook servers.yml s3.yml --limit offsite
   aws --endpoint-url https://offsite-s3.example.internal:8333 s3 mb s3://tfstate
   ```

2. Создайте сети и поставьте ОС:

   ```bash
   cd terraform/envs/prod/servers
   terraform init -backend-config=../../../backend.hcl
   terraform apply
   ```

3. Подготовьте серверы, поставьте S3 и Kubernetes:

   ```bash
   cd ansible
   ansible-playbook site.yml
   ssh ops@10.0.20.11 sudo cat /etc/kubernetes/admin.conf > ../kubeconfig
   ```

4. Создайте бакеты для бэкапов:

   ```bash
   cd terraform/envs/prod/storage
   terraform init -backend-config=../../../backend.hcl
   terraform apply
   ```

5. Запустите Flux. Дальше он сам поставит всё остальное.

   ```bash
   export KUBECONFIG=$PWD/kubeconfig
   flux install
   kubectl -n flux-system create secret generic sops-age --from-file=age.agekey="$SOPS_AGE_KEY_FILE"
   flux create secret git flux-system --url=ssh://git@git.example.internal/platform/devops-homework.git --private-key-file=deploy_key
   kubectl apply -k gitops/clusters/prod
   ```

Чтобы проверить результат, запустите:

```bash
flux get all -A                        # всё в состоянии Ready
curl https://app.example.internal/readyz
scripts/failover-test.sh               # убивает primary и ищет потерянные записи
scripts/backup-restore-test.sh         # восстанавливает бэкап в отдельный кластер
```

## Чего Terraform не делает

- **Не включает серверы в первый раз.** Человек монтирует сервер, подключает BMC и собирает RAID. MAAS находит сервер по сети и хранит доступ к BMC.
- **Не настраивает коммутаторы.** Сеть BMC (VLAN 99) не имеет шлюза. Доступ к ней сетевой инженер открывает только серверу MAAS.
- **Не настраивает ОС.** Диски, SSH и firewall — работа Ansible.
- **Не ставит Kubernetes.** Его ставит Kubespray.

## Безопасность

| Что защищаем | Как | Где |
|---|---|---|
| Серверы | Диски зашифрованы, SSH только по ключам, закрыты все порты, кроме нужных | `ansible/servers.yml` |
| API Kubernetes | Секреты в etcd зашифрованы, каждый запрос попадает в журнал. Люди только читают | `ansible/inventory/*/group_vars/k8s_cluster.yml`, `gitops/infrastructure/configs/rbac.yaml` |
| Сеть подов | В `app` и `db` запрещено всё, кроме явно разрешённого | `gitops/infrastructure/namespaces` |
| Поды | Без root и лишних привилегий, без токена Kubernetes, корневая ФС только для чтения | `gitops/infrastructure/namespaces`, `policies/pods.yaml` |
| Образы | Только из списка и с дайджестом | `policies/images.yaml` |
| Вход снаружи | Только через Envoy Gateway по TLS. `NodePort` и `externalIPs` запрещены | `policies/services.yaml` |
| Ресурсы | При нехватке первым уступает копирование бэкапов, последней — база | `gitops/infrastructure/configs/priority-classes.yaml` |
| База | TLS, отдельные роли, журнал `pgaudit`. Кластер и архив нельзя удалить одной командой | `gitops/apps/postgres`, `policies/protected.yaml` |
| Бэкапы | Шифруются до отправки на площадку, там их нельзя удалить 30 дней | `gitops/apps/offsite` |

Папка `policies` лежит в `gitops/infrastructure/configs`. Это политики Kyverno, но исполняет их сам API-сервер. Если политика не пустила под, причина видна в событиях: `kubectl -n app get events`.

## Секреты

- В git лежат только файлы `*.sops.yaml`. Их расшифровывают Flux и Ansible ключом age.
- Ключ age храните вне основного ЦОД в двух местах. Без него не открыть ни секреты, ни копию бэкапов на площадке.
- В state Terraform нет паролей базы, ключей S3 и паролей BMC.
- Чтобы сменить пароль базы, измените `pg-role-app.sops.yaml` и `app-db.sops.yaml` командой `sops`. Затем увеличьте `secretRevision` в `gitops/apps/app/release.yaml` и сделайте коммит.

До запуска добавьте получателя алертов в `gitops/infrastructure/controllers/monitoring.yaml`. Сейчас Alertmanager никуда не отправляет сообщения.
