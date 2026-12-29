terraform {
  required_version = ">= 1.11"

  required_providers {
    authzero = {
      source  = "authzerodotdev/authzero"
      version = ">= 0.2.0"
    }
  }
}
