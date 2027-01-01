terraform {
  required_version = ">= 1.11"

  required_providers {
    authzero = {
      source = "authzerodotdev/authzero"
    }
  }
}

provider "authzero" {
  client_id        = "deployment"
  private_key_file = "deployment.pem"
}

variable "client_secrets" {
  type      = map(string)
  default   = {}
  sensitive = true
  ephemeral = true
}

module "saas" {
  source      = "../.."
  application = "production"

  client = {
    name          = "Orders"
    redirect_uris = ["https://app.example.com/callback"]
  }

  api = {
    identifier             = "https://api.example.com"
    name                   = "Orders API"
    scopes                 = ["orders"]
    entitlement_namespaces = ["orders"]
  }

  permissions = {
    "orders:read"  = "See orders"
    "orders:write" = "Create and change orders"
  }

  roles = {
    viewer = { description = "Sees orders", permissions = ["orders:read"] }
    editor = { description = "Works with orders", permissions = ["orders:read", "orders:write"] }
  }

  security = {
    attack_mode = "block"
    dlp         = { payment_card = "block", private_key = "block" }
  }

  domain = { name = "auth.example.com" }

  customers = {
    example-company = {
      name = "Example company"
      sso = {
        issuer  = "https://login.example.org"
        domains = ["example.org"]
      }
    }
  }

  client_secrets = var.client_secrets
}

output "domain_records" {
  value = module.saas.domain_records
}

output "customers" {
  value = module.saas.customers
}
