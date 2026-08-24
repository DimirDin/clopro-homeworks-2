variable "zone" {
  description = "Availability zone for all resources"
  type        = string
  default     = "ru-central1-a"
}

variable "vpc_name" {
  description = "Name of the VPC network"
  type        = string
  default     = "netology-lamp-vpc"
}

variable "public_subnet_cidr" {
  description = "CIDR of the public subnet the instance group lives in"
  type        = string
  default     = "192.168.30.0/24"
}

variable "bucket_name" {
  description = "Globally unique name of the Object Storage bucket"
  type        = string
  default     = "gridin-netology-20260824"
}

variable "image_object_key" {
  description = "Key of the picture inside the bucket"
  type        = string
  default     = "cloud.png"
}

variable "image_source_path" {
  description = "Local path to the picture uploaded into the bucket"
  type        = string
  default     = "img/cloud.png"
}

variable "lamp_image_id" {
  description = "LAMP image recommended by the assignment"
  type        = string
  default     = "fd827b91d99psvq5fjit"
}

variable "instance_count" {
  description = "Fixed size of the instance group"
  type        = number
  default     = 3
}

variable "vm_user" {
  description = "Login created on every VM"
  type        = string
  default     = "ubuntu"
}

variable "ssh_public_key_path" {
  description = "Path to the SSH public key placed on every VM"
  type        = string
  default     = "~/.ssh/id_ed25519.pub"
}
