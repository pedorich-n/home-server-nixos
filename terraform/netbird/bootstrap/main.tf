module "onepassword" {
  source = "../../modules/onepassword"
  items  = ["Netbird_Terraform"]
}

resource "netbird_group" "servers" {
  name = "servers"
}

resource "netbird_setup_key" "server" {
  name           = var.server_hostname
  type           = "one-off"
  expiry_seconds = 7 * 24 * 60 * 60
  auto_groups    = [netbird_group.servers.id]
}

resource "onepassword_item" "setup_keys" {
  vault    = module.onepassword.vault_homelab.uuid
  title    = "Netbird_Setup_Keys"
  category = "secure_note"
  tags     = ["Managed By Terraform"]

  section {
    label = var.server_hostname

    field {
      label = "id"
      type  = "STRING"
      value = netbird_setup_key.server.id
    }

    field {
      label = "key"
      type  = "CONCEALED"
      value = netbird_setup_key.server.key
    }
  }
}
