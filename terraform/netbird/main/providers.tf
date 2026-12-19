provider "netbird" {
  token = module.onepassword.secrets.Netbird_Terraform.API.key
}
