locals {
  lb_address = one(one(yandex_lb_network_load_balancer.lamp.listener).external_address_spec).address
}

output "bucket_name" {
  value = yandex_storage_bucket.images.bucket
}

output "picture_url" {
  value = local.picture_url
}

output "load_balancer_ip" {
  value = local.lb_address
}

output "web_url" {
  value = "http://${local.lb_address}/"
}

output "instance_group_id" {
  value = yandex_compute_instance_group.lamp.id
}
