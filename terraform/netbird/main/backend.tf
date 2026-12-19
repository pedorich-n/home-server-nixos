terraform {
  backend "s3" {
    key = "homelab/netbird/main/terraform.tfstate"
  }
}
