variable "name" {
  type = string
}

variable "networks" {
  description = "Сети площадки. Сеть BMC задают без шлюза: из неё нет маршрута наружу."
  type = map(object({
    vlan        = number
    cidr        = string
    gateway     = optional(string)
    dns_servers = optional(list(string), [])
  }))
}

variable "reserved_ranges" {
  type = map(object({
    network = string
    start   = string
    end     = string
  }))
  default = {}
}
