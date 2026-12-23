provider "maas" {
  api_url = "http://maas.example.internal:5240/MAAS"
  # Ключ API берётся из переменной MAAS_API_KEY
}

module "network" {
  source = "../../../modules/network"
  name   = "dev"

  networks = {
    cluster = { vlan = 30, cidr = "10.0.30.0/24", gateway = "10.0.30.1", dns_servers = ["10.0.30.1"] }
  }
  reserved_ranges = {
    kube-vip = { network = "cluster", start = "10.0.30.10", end = "10.0.30.10" }
    metallb  = { network = "cluster", start = "10.0.30.200", end = "10.0.30.219" }
  }
}

# Для dev хватает виртуалок, которые заведены в тот же MAAS
module "nodes" {
  source      = "../../../modules/nodes"
  subnet_cidr = module.network.cidrs["cluster"]
  interface   = "enp5s0"
  ssh_keys    = var.ssh_keys

  nodes = {
    dev-cp-1     = { rack = "rack-a", ip = "10.0.30.11" }
    dev-worker-1 = { rack = "rack-a", ip = "10.0.30.21" }
    dev-worker-2 = { rack = "rack-b", ip = "10.0.30.22" }
    dev-backup   = { rack = "rack-b", ip = "10.0.30.31" }
  }
}
