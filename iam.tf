# Service account used by the instance group to create and delete VMs
resource "yandex_iam_service_account" "ig" {
  name        = "ig-sa"
  description = "Service account of the LAMP instance group"
}

resource "yandex_resourcemanager_folder_iam_member" "ig_editor" {
  folder_id = data.yandex_client_config.this.folder_id
  role      = "editor"
  member    = "serviceAccount:${yandex_iam_service_account.ig.id}"
}

# Service account used by Terraform to manage the Object Storage bucket
resource "yandex_iam_service_account" "storage" {
  name        = "storage-sa"
  description = "Service account owning the Object Storage bucket"
}

resource "yandex_resourcemanager_folder_iam_member" "storage_admin" {
  folder_id = data.yandex_client_config.this.folder_id
  role      = "storage.admin"
  member    = "serviceAccount:${yandex_iam_service_account.storage.id}"
}

resource "yandex_iam_service_account_static_access_key" "storage" {
  service_account_id = yandex_iam_service_account.storage.id
  description        = "Static access key for the Object Storage bucket"

  depends_on = [yandex_resourcemanager_folder_iam_member.storage_admin]
}

data "yandex_client_config" "this" {}
