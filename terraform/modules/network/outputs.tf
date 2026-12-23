output "cidrs" {
  value = { for name, subnet in maas_subnet.this : name => subnet.cidr }
}
