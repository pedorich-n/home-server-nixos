terraform {
  required_version = ">= 1.10.0"

  required_providers {
    tailscale = {
      source  = "tailscale/tailscale"
      version = "~> 0.30"
    }

    onepassword = {
      source  = "1Password/onepassword"
      version = "~> 3.0"
    }

    assert = {
      source  = "hashicorp/assert"
      version = "~> 0.16"
    }

    local = {
      source  = "hashicorp/local"
      version = "~> 2.0"
    }
  }
}
