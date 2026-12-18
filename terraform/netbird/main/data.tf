module "onepassword" {
  source = "../../modules/onepassword"
  items  = ["Netbird_Terraform"]
}

data "netbird_group" "all" {
  name = "All"
}

data "netbird_group" "servers" {
  name = "servers"
}

data "netbird_peer" "server" {
  name = var.server_hostname
}

resource "netbird_dns_settings" "main" {
  disabled_management_groups = [data.netbird_group.servers.id]
}
