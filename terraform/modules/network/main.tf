resource "maas_fabric" "this" {
  name = var.name
}

resource "maas_space" "this" {
  for_each = var.networks
  name     = "${var.name}-${each.key}"
}

resource "maas_vlan" "this" {
  for_each = var.networks
  fabric   = maas_fabric.this.id
  vid      = each.value.vlan
  name     = each.key
  space    = maas_space.this[each.key].name
}

resource "maas_subnet" "this" {
  for_each    = var.networks
  name        = "${var.name}-${each.key}"
  fabric      = maas_fabric.this.id
  vlan        = maas_vlan.this[each.key].vid
  cidr        = each.value.cidr
  gateway_ip  = each.value.gateway
  dns_servers = each.value.dns_servers
}

# Адреса, которые MAAS не должен раздавать: общий адрес API и пул MetalLB
resource "maas_subnet_ip_range" "reserved" {
  for_each = var.reserved_ranges
  subnet   = maas_subnet.this[each.value.network].id
  type     = "reserved"
  start_ip = each.value.start
  end_ip   = each.value.end
  comment  = each.key
}
