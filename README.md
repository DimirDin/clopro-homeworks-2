# Домашнее задание к занятию «Вычислительные мощности. Балансировщики нагрузки»

Выполнено задание 1 (Yandex Cloud), пункты 1–3. Пункт 4 (Application Load Balancer)
и задание 2 (AWS) — со звёздочкой, не выполнялись.

## Манифесты

| Файл | Назначение |
|---|---|
| [versions.tf](versions.tf) | версия Terraform и провайдер `yandex-cloud/yandex` |
| [variables.tf](variables.tf) | переменные (зона, CIDR, имя бакета, образ LAMP, размер группы) |
| [network.tf](network.tf) | VPC и публичная подсеть `192.168.30.0/24` |
| [iam.tf](iam.tf) | сервисные аккаунты группы ВМ и Object Storage, статический ключ доступа |
| [storage.tf](storage.tf) | бакет Object Storage и публично доступная картинка в нём |
| [instance_group.tf](instance_group.tf) | Instance Group из трёх ВМ с LAMP, `user_data` и проверкой состояния |
| [load_balancer.tf](load_balancer.tf) | сетевой балансировщик и его healthcheck |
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
  и собственным HTTP healthcheck.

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
