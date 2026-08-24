locals {
  # start page of every VM in the group: it shows the host name and
  # the picture that lies in the Object Storage bucket
  user_data = <<-EOT
    #cloud-config
    users:
      - name: ${var.vm_user}
        groups: sudo
        shell: /bin/bash
        sudo: 'ALL=(ALL) NOPASSWD:ALL'
        ssh_authorized_keys:
          - ${trimspace(file(pathexpand(var.ssh_public_key_path)))}
    write_files:
      - path: /var/www/html/index.php
        permissions: '0644'
        content: |
          <html>
            <head><meta charset="utf-8"><title>LAMP in Yandex Cloud</title></head>
            <body>
              <h1>Netology LAMP</h1>
              <p>Served by <b><?php echo gethostname(); ?></b></p>
              <p><a href="${local.picture_url}">Picture in Object Storage</a></p>
              <img src="${local.picture_url}" width="320">
            </body>
          </html>
    runcmd:
      - rm -f /var/www/html/index.html
      - systemctl restart apache2
  EOT
}

resource "yandex_compute_instance_group" "lamp" {
  name               = "lamp-ig"
  folder_id          = data.yandex_client_config.this.folder_id
  service_account_id = yandex_iam_service_account.ig.id

  instance_template {
    platform_id = "standard-v3"

    resources {
      cores         = 2
      memory        = 2
      core_fraction = 20
    }

    boot_disk {
      initialize_params {
        image_id = var.lamp_image_id
        size     = 10
      }
    }

    network_interface {
      network_id = yandex_vpc_network.this.id
      subnet_ids = [yandex_vpc_subnet.public.id]
      nat        = true
    }

    metadata = {
      user-data = local.user_data
    }

    scheduling_policy {
      preemptible = true
    }
  }

  scale_policy {
    fixed_scale {
      size = var.instance_count
    }
  }

  allocation_policy {
    zones = [var.zone]
  }

  deploy_policy {
    max_unavailable = 1
    max_expansion   = 1
  }

  # a VM that stops answering is recreated automatically
  health_check {
    interval            = 10
    timeout             = 3
    healthy_threshold   = 2
    unhealthy_threshold = 3

    http_options {
      port = 80
      path = "/"
    }
  }

  # target group for the network load balancer
  load_balancer {
    target_group_name = "lamp-target-group"
  }

  depends_on = [yandex_resourcemanager_folder_iam_member.ig_editor]
}
