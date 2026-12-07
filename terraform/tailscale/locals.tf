locals {
  tags = {
    ssh    = "tag:ssh",
    server = "tag:server",
    router = "tag:router",
    subnet = "tag:subnet"
  }

  oauth_clients = {
    server = tailscale_oauth_client.server
  }
}
