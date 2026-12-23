variable "nodes" {
  description = "Имя сервера в MAAS => стойка (зона MAAS) и адрес"
  type = map(object({
    rack = string
    ip   = string
  }))
}

variable "subnet_cidr" {
  type = string
}

variable "interface" {
  description = "Интерфейс или bond, который создан при вводе сервера в MAAS"
  type        = string
  default     = "bond0"
}

variable "distro_series" {
  type    = string
  default = "noble"
}

variable "ssh_keys" {
  description = "Открытые ключи администраторов"
  type        = list(string)
}
