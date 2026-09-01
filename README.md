# Домашнее задание к занятию «Вычислительные мощности. Балансировщики нагрузки»

Выполнено задание 1 (Yandex Cloud) целиком, пункты 1–4, включая дополнительный пункт 4
(Application Load Balancer). Задание 2 (AWS) — со звёздочкой, не выполнялось.

## Манифесты

| Файл | Назначение |
|---|---|
| [versions.tf](versions.tf) | версия Terraform и провайдер `yandex-cloud/yandex` |
| [variables.tf](variables.tf) | переменные (зона, CIDR, имя бакета, образ LAMP, размер группы) |
| [network.tf](network.tf) | VPC и публичная подсеть `192.168.30.0/24` |
| [iam.tf](iam.tf) | сервисные аккаунты группы ВМ и Object Storage, статический ключ доступа |
| [storage.tf](storage.tf) | бакет Object Storage и публично доступная картинка в нём |
| [instance_group.tf](instance_group.tf) | Instance Group из трёх ВМ с LAMP, `user_data` и проверкой состояния |
| [load_balancer.tf](load_balancer.tf) | сетевой балансировщик и его healthcheck (п. 1.3) |
| [alb.tf](alb.tf) | Application Load Balancer: целевая группа, backend group, роутер, ALB (п. 1.4) |
| [outputs.tf](outputs.tf) | адрес балансировщика и ссылка на картинку |
| [img/cloud.png](img/cloud.png) | картинка, которая заливается в бакет |
| [screenshots/](screenshots) | скриншоты вывода команд |

Учётные данные Terraform берутся из окружения:

```bash
export YC_TOKEN=$(yc config get token)
export YC_CLOUD_ID=$(yc config get cloud-id)
export YC_FOLDER_ID=$(yc config get folder-id)
```

## Что создано

* бакет Object Storage `gridin-netology-20260824` с анонимным доступом на чтение
  и объектом `cloud.png` с ACL `public-read`;
* Instance Group `lamp-ig` фиксированного размера из трёх ВМ на образе LAMP
  `fd827b91d99psvq5fjit`; стартовая страница задаётся через `metadata.user-data`
  (cloud-init) и содержит ссылку на картинку из бакета;
* проверка состояния ВМ в группе — HTTP `GET /` на порт 80;
* целевая группа `lamp-target-group`, создаваемая самой Instance Group;
* сетевой балансировщик `lamp-nlb` типа `external` со слушателем на порту 80
  и собственным HTTP healthcheck;
* Application Load Balancer `lamp-alb` с backend group, HTTP-роутером, виртуальным хостом
  и проверкой состояния бэкендов (пункт 1.4).

## terraform apply

![terraform apply](screenshots/01-terraform-apply.png)

```console
$ terraform apply -auto-approve
yandex_iam_service_account.storage: Creation complete after 3s [id=aje6maomcujd0rcimsgb]
yandex_iam_service_account.ig: Creation complete after 4s [id=ajen8lasnrc3hl2h94ec]
yandex_resourcemanager_folder_iam_member.storage_admin: Creation complete after 4s
yandex_iam_service_account_static_access_key.storage: Creation complete after 1s [id=aje2u501ippjo3sjqifj]
yandex_storage_bucket.images: Creation complete after 8s [id=gridin-netology-20260824]
yandex_storage_object.picture: Creation complete after 1s [id=cloud.png]
yandex_resourcemanager_folder_iam_member.ig_editor: Creation complete after 6s
yandex_vpc_network.this: Creation complete after 2s [id=enpf9tengppa7foo06id]
yandex_vpc_subnet.public: Creation complete after 1s [id=e9beaavvr6f7q9k6ursb]
yandex_compute_instance_group.lamp: Creation complete after 2m51s [id=cl1hnjbrt1f1f1hfgn8e]
yandex_lb_network_load_balancer.lamp: Creation complete after 4s [id=enp9d4l67dn4ho7sbqa3]

Apply complete! Resources: 11 added, 0 changed, 0 destroyed.

Outputs:

bucket_name = "gridin-netology-20260824"
instance_group_id = "cl1hnjbrt1f1f1hfgn8e"
load_balancer_ip = "158.160.159.137"
picture_url = "https://storage.yandexcloud.net/gridin-netology-20260824/cloud.png"
web_url = "http://158.160.159.137/"
```

## Картинка доступна из интернета

![картинка в бакете](screenshots/02-bucket-object.png)

```console
$ curl -sI https://storage.yandexcloud.net/gridin-netology-20260824/cloud.png
HTTP/2 200
server: nginx
date: Mon, 24 Aug 2026 19:39:09 GMT
content-type: image/png
content-length: 62449
accept-ranges: bytes
```

## Группа ВМ и балансировщик

![группа ВМ и балансировщик](screenshots/03-instance-group-lb.png)

```console
$ yc compute instance list
+----------------------+---------------------------+---------------+---------+----------------+---------------+
|          ID          |           NAME            |    ZONE ID    | STATUS  |  EXTERNAL IP   |  INTERNAL IP  |
+----------------------+---------------------------+---------------+---------+----------------+---------------+
| fhm38rf06c8v3fs5psre | cl1hnjbrt1f1f1hfgn8e-osac | ru-central1-a | RUNNING | 84.252.131.217 | 192.168.30.7  |
| fhmpu05mrj065e991ued | cl1hnjbrt1f1f1hfgn8e-yvyk | ru-central1-a | RUNNING | 93.77.179.120  | 192.168.30.27 |
| fhmt3gtqk7oa9iegsu03 | cl1hnjbrt1f1f1hfgn8e-iqah | ru-central1-a | RUNNING | 93.77.178.49   | 192.168.30.14 |
+----------------------+---------------------------+---------------+---------+----------------+---------------+

$ yc load-balancer network-load-balancer get enp9d4l67dn4ho7sbqa3
attached_target_groups:
  - target_group_id: enpa47tla5dontic5tmn
    health_checks:
      - name: http
        interval: 5s
        timeout: 2s
        unhealthy_threshold: "3"
        healthy_threshold: "2"
        http_options:
          port: "80"
          path: /
```

## Стартовая страница через балансировщик

![балансировка запросов](screenshots/04-balancing.png)

```console
$ curl http://158.160.159.137/
<html>
  <head><meta charset="utf-8"><title>LAMP in Yandex Cloud</title></head>
  <body>
    <h1>Netology LAMP</h1>
    <p>Served by <b>cl1hnjbrt1f1f1hfgn8e-osac</b></p>
    <p><a href="https://storage.yandexcloud.net/gridin-netology-20260824/cloud.png">Picture in Object Storage</a></p>
    <img src="https://storage.yandexcloud.net/gridin-netology-20260824/cloud.png" width="320">
  </body>
</html>
```

Балансировщик действительно раскидывает запросы по всем трём ВМ — имя хоста меняется:

```console
$ for i in $(seq 1 6); do curl -s http://158.160.159.137/ | grep -o 'Served by <b>[^<]*'; done
Served by <b>cl1hnjbrt1f1f1hfgn8e-osac
Served by <b>cl1hnjbrt1f1f1hfgn8e-iqah
Served by <b>cl1hnjbrt1f1f1hfgn8e-iqah
Served by <b>cl1hnjbrt1f1f1hfgn8e-yvyk
Served by <b>cl1hnjbrt1f1f1hfgn8e-yvyk
Served by <b>cl1hnjbrt1f1f1hfgn8e-yvyk
```

## Проверка работоспособности с удалением ВМ

![проверка с удалением ВМ](screenshots/05-vm-deleted.png)

Удаляем одну ВМ из группы и продолжаем опрашивать балансировщик:

```console
$ yc compute instance delete fhm38rf06c8v3fs5psre
...1s...6s...12s...17s...23s...28s...done (31s)

$ for i in $(seq 1 8); do curl -s http://158.160.159.137/ | grep -o 'Served by <b>[^<]*'; sleep 3; done
Served by <b>cl1hnjbrt1f1f1hfgn8e-iqah
Served by <b>cl1hnjbrt1f1f1hfgn8e-yvyk
Served by <b>cl1hnjbrt1f1f1hfgn8e-iqah
Served by <b>cl1hnjbrt1f1f1hfgn8e-yvyk
Served by <b>cl1hnjbrt1f1f1hfgn8e-iqah
Served by <b>cl1hnjbrt1f1f1hfgn8e-iqah
Served by <b>cl1hnjbrt1f1f1hfgn8e-yvyk
Served by <b>cl1hnjbrt1f1f1hfgn8e-iqah
```

Ни один запрос не потерян: балансировщик сразу перестал отдавать трафик на удалённую ВМ.
Группа при этом сама восстановила третий инстанс:

```console
$ while true; do yc compute instance-group list-instances cl1hnjbrt1f1f1hfgn8e; sleep 15; done
RUNNING_ACTUAL,RUNNING_ACTUAL,CREATING_INSTANCE
RUNNING_ACTUAL,RUNNING_ACTUAL,CREATING_INSTANCE
RUNNING_ACTUAL,RUNNING_ACTUAL,CHECKING_HEALTH
RUNNING_ACTUAL,RUNNING_ACTUAL,CHECKING_HEALTH
RUNNING_ACTUAL,RUNNING_ACTUAL,CHECKING_HEALTH
RUNNING_ACTUAL,RUNNING_ACTUAL,CHECKING_HEALTH
RUNNING_ACTUAL,RUNNING_ACTUAL,OPENING_TRAFFIC
RUNNING_ACTUAL,RUNNING_ACTUAL,OPENING_TRAFFIC
RUNNING_ACTUAL,RUNNING_ACTUAL,RUNNING_ACTUAL
```

Видны все стадии: пересоздание ВМ, ожидание healthcheck и только затем возврат в балансировку.

## Задание 1.4. Application Load Balancer

Схема ресурсов ALB такая:

```
lamp-alb  ->  listener :80  ->  lamp-http-router  ->  lamp-virtual-host
                                                          |
                                                   lamp-backend-group
                                                    (healthcheck GET /)
                                                          |
                                                  lamp-alb-target-group
                                                    (3 ВМ инстанс-группы)
```

### Почему целевая группа ALB собирается отдельно

Инстанс-группа умеет сама регистрировать свои ВМ в целевой группе балансировщика,
но только в одной. При попытке указать сразу два блока Yandex Cloud отвечает отказом:

```console
Error: Validation failed:
  - load_balancer_spec: Only one of (load_balancer_spec, application_load_balancer_spec) can be specified
  - application_load_balancer_spec: Only one of (load_balancer_spec, application_load_balancer_spec) can be specified
```

Сетевой балансировщик из пункта 1.3 уже занимает этот блок, а ломать зачтённое задание
не хотелось. Поэтому целевая группа для ALB собирается из адресов тех же самых ВМ
через `dynamic`-блок ([alb.tf](alb.tf)):

```hcl
resource "yandex_alb_target_group" "lamp" {
  name = "lamp-alb-target-group"

  dynamic "target" {
    for_each = yandex_compute_instance_group.lamp.instances

    content {
      subnet_id  = target.value.network_interface[0].subnet_id
      ip_address = target.value.network_interface[0].ip_address
    }
  }
}
```

Плата за это — состав целевой группы фиксируется на момент `apply`: когда инстанс-группа
сама пересоздаст ВМ, у новой машины будет другой адрес, и целевую группу нужно освежить
повторным `terraform apply`. Если ALB нужен как единственный балансировщик, правильнее
отдать блок `application_load_balancer` самой инстанс-группе и удалить NLB.

### terraform apply

![terraform apply ALB](screenshots/06-alb-apply.png)

```console
$ terraform apply -auto-approve
yandex_alb_http_router.lamp: Creation complete after 2s [id=ds7t1d0sppugakqem6on]
yandex_alb_load_balancer.lamp: Creation complete after 5m42s [id=ds7bl8t74m18l1cm19uc]
yandex_compute_instance_group.lamp: Creation complete after 2m17s [id=cl1m0k9i7trtd3dk24ql]
yandex_alb_target_group.lamp: Creation complete after 0s [id=ds7gng0b84lm2c728mgv]
yandex_lb_network_load_balancer.lamp: Creation complete after 4s [id=enp85eoqqfojtg4danne]
yandex_alb_backend_group.lamp: Creation complete after 1s [id=ds7ogt4psnp6t0fr83km]
yandex_alb_virtual_host.lamp: Creation complete after 3s [id=ds7t1d0sppugakqem6on/lamp-virtual-host]

Apply complete! Resources: 15 added, 0 changed, 0 destroyed.

Outputs:

alb_ip = "81.26.186.88"
alb_url = "http://81.26.186.88/"
load_balancer_ip = "158.160.166.215"
```

Обратите внимание на время: сам ALB поднимается почти шесть минут — это нормально.

### Конфигурация ALB и проверка состояния

![конфигурация ALB](screenshots/07-alb-config.png)

```console
$ yc alb load-balancer get ds7bl8t74m18l1cm19uc
name: lamp-alb
status: ACTIVE
listeners:
  - name: http
    endpoints:
      - addresses:
          - external_ipv4_address:
              address: 81.26.186.88
        ports:
          - "80"
    http:
      handler:
        http_router_id: ds7t1d0sppugakqem6on

$ yc alb backend-group get ds7ogt4psnp6t0fr83km
name: lamp-backend-group
http:
  backends:
    - name: lamp-http-backend
      port: "80"
      target_groups:
        target_group_ids:
          - ds7gng0b84lm2c728mgv
      healthchecks:
        - timeout: 2s
          interval: 5s
          healthy_threshold: "2"
          unhealthy_threshold: "3"
          http:
            path: /
```

Проверка состояния отрабатывает — все три бэкенда в статусе `HEALTHY`:

![состояние бэкендов ALB](screenshots/08-alb-target-states.png)

```console
$ yc alb load-balancer target-states ds7bl8t74m18l1cm19uc       --backend-group-id ds7ogt4psnp6t0fr83km --target-group-id ds7gng0b84lm2c728mgv
- status:
    zone_statuses:
      - zone_id: ru-central1-a
        status: HEALTHY
  target:
    ip_address: 192.168.30.21
    subnet_id: e9bghsj0ofdnod5tb5hc
- status:
    zone_statuses:
      - zone_id: ru-central1-a
        status: HEALTHY
  target:
    ip_address: 192.168.30.6
    subnet_id: e9bghsj0ofdnod5tb5hc
- status:
    zone_statuses:
      - zone_id: ru-central1-a
        status: HEALTHY
  target:
    ip_address: 192.168.30.10
    subnet_id: e9bghsj0ofdnod5tb5hc
```

### ALB отдаёт страницу и балансирует

![балансировка через ALB](screenshots/09-alb-balancing.png)

```console
$ curl http://81.26.186.88/
<html>
  <head><meta charset="utf-8"><title>LAMP in Yandex Cloud</title></head>
  <body>
    <h1>Netology LAMP</h1>
    <p>Served by <b>cl1m0k9i7trtd3dk24ql-yzix</b></p>
    <p><a href="https://storage.yandexcloud.net/gridin-netology-20260824/cloud.png">Picture in Object Storage</a></p>
    <img src="https://storage.yandexcloud.net/gridin-netology-20260824/cloud.png" width="320">
  </body>
</html>

$ for i in $(seq 1 12); do curl -s http://81.26.186.88/ | grep -o 'Served by <b>[^<]*'; done | sort | uniq -c
   4 Served by <b>cl1m0k9i7trtd3dk24ql-epok
   4 Served by <b>cl1m0k9i7trtd3dk24ql-yfin
   4 Served by <b>cl1m0k9i7trtd3dk24ql-yzix
```

Ровно по четыре запроса на каждую из трёх ВМ. Сетевой балансировщик из пункта 1.3
при этом продолжает работать параллельно:

```console
$ for i in $(seq 1 3); do curl -s http://158.160.166.215/ | grep -o 'Served by <b>[^<]*'; done
Served by <b>cl1m0k9i7trtd3dk24ql-yfin
Served by <b>cl1m0k9i7trtd3dk24ql-epok
Served by <b>cl1m0k9i7trtd3dk24ql-epok
```
