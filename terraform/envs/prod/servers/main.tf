provider "maas" {
  api_url = "http://maas.example.internal:5240/MAAS"
  # Ключ API берётся из переменной MAAS_API_KEY
}

module "network" {
  source = "../../../modules/network"
  name   = "prod"

  networks = {
    cluster = { vlan = 20, cidr = "10.0.20.0/24", gateway = "10.0.20.1", dns_servers = ["10.0.20.1"] }
    bmc     = { vlan = 99, cidr = "10.0.99.0/24" }
  }
  reserved_ranges = {
    kube-vip = { network = "cluster", start = "10.0.20.10", end = "10.0.20.10" }
    metallb  = { network = "cluster", start = "10.0.20.200", end = "10.0.20.219" }
  }
}

# Большинство control-plane и воркеров стоит в стойке A. Причина: decisions.md, решение 5.
module "nodes" {
  source      = "../../../modules/nodes"
  subnet_cidr = module.network.cidrs["cluster"]
  ssh_keys    = var.ssh_keys

  nodes = {
    cp-1     = { rack = "rack-a", ip = "10.0.20.11" }
    cp-2     = { rack = "rack-a", ip = "10.0.20.12" }
    cp-3     = { rack = "rack-b", ip = "10.0.20.13" }
    worker-1 = { rack = "rack-a", ip = "10.0.20.21" }
    worker-2 = { rack = "rack-a", ip = "10.0.20.22" }
    worker-3 = { rack = "rack-b", ip = "10.0.20.23" }
    backup   = { rack = "rack-b", ip = "10.0.20.31" }
  }
}
