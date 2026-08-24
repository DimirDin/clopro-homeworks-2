terraform {
  required_version = ">= 1.5"

  required_providers {
    yandex = {
      source  = "yandex-cloud/yandex"
      version = "~> 0.129"
    }
  }
}

# Credentials are taken from the environment:
# YC_TOKEN, YC_CLOUD_ID, YC_FOLDER_ID
provider "yandex" {
  zone = var.zone
}
