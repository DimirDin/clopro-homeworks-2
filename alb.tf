# --- Application Load Balancer (задание 1.4) -------------------------------
# Инстанс-группа уже отдаёт свои ВМ сетевому балансировщику (задание 1.3),
# а Yandex Cloud разрешает группе только одну целевую группу:
#   "Only one of (load_balancer_spec, application_load_balancer_spec) can be specified".
# Поэтому целевая группа для ALB собирается из адресов тех же ВМ.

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

resource "yandex_alb_backend_group" "lamp" {
  name = "lamp-backend-group"

  http_backend {
    name             = "lamp-http-backend"
    weight           = 1
    port             = 80
    target_group_ids = [yandex_alb_target_group.lamp.id]

    # проверка состояния бэкендов силами самого ALB
    healthcheck {
      interval            = "5s"
      timeout             = "2s"
      healthy_threshold   = 2
      unhealthy_threshold = 3

      http_healthcheck {
        path = "/"
      }
    }

    load_balancing_config {
      panic_threshold = 50
    }
  }
}

resource "yandex_alb_http_router" "lamp" {
  name = "lamp-http-router"
}

resource "yandex_alb_virtual_host" "lamp" {
  name           = "lamp-virtual-host"
  http_router_id = yandex_alb_http_router.lamp.id

  route {
    name = "root"

    http_route {
      http_route_action {
        backend_group_id = yandex_alb_backend_group.lamp.id
        timeout          = "10s"
      }
    }
  }
}

resource "yandex_alb_load_balancer" "lamp" {
  name       = "lamp-alb"
  network_id = yandex_vpc_network.this.id

  allocation_policy {
    location {
      zone_id   = var.zone
      subnet_id = yandex_vpc_subnet.public.id
    }
  }

  listener {
    name = "http"

    endpoint {
      address {
        external_ipv4_address {}
      }
      ports = [80]
    }

    http {
      handler {
        http_router_id = yandex_alb_http_router.lamp.id
      }
    }
  }
}
