terraform {
  backend "s3" {
    key = "homelab/netbird/bootstrap/terraform.tfstate"
  }
}
