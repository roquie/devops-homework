# Серверы уже заведены в MAAS: он нашёл их по PXE и хранит доступ к BMC.
# Поэтому паролей BMC нет ни в коде, ни в state.
resource "maas_instance" "this" {
  for_each = var.nodes

  allocate_params {
    hostname = each.key
    zone     = each.value.rack
  }

  network_interfaces {
    name        = var.interface
    subnet_cidr = var.subnet_cidr
    ip_address  = each.value.ip
  }

  deploy_params {
    distro_series = var.distro_series
    user_data = templatefile("${path.module}/cloud-init.yaml.tftpl", {
      ssh_keys = var.ssh_keys
    })
  }

  release_params {
    erase = true
  }

  lifecycle {
    # Новый ключ SSH раздаёт Ansible. Переустанавливать из-за него сервер нельзя.
    ignore_changes = [deploy_params]
  }
}
