resource "netbird_group" "clients" {
  name = "clients"
}

resource "netbird_policy" "clients_to_servers" {
  name        = "clients-to-servers"
  description = "Allow user devices to initiate connections to servers"
  enabled     = true

  rule {
    name          = "clients-to-servers"
    enabled       = true
    action        = "accept"
    bidirectional = false
    protocol      = "all"
    sources       = [netbird_group.clients.id]
    destinations  = [data.netbird_group.servers.id]
  }
}
