resource "netbird_dns_zone" "local" {
  name                 = "homelab-local"
  domain               = var.local_domain
  enabled              = true
  enable_search_domain = false
  distribution_groups  = [data.netbird_group.all.id]
}

resource "netbird_dns_record" "local" {
  for_each = toset([var.local_domain, "*.${var.local_domain}"])

  zone_id = netbird_dns_zone.local.id
  name    = each.value
  type    = "A"
  content = data.netbird_peer.server.ip
  ttl     = 300
}
