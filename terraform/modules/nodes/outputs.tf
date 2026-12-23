output "addresses" {
  description = "Те же адреса записаны в ansible/inventory"
  value       = { for name, node in var.nodes : name => node.ip }
}
