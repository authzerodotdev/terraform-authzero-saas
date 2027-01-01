variable "application" {
  type        = string
  description = "The name of the application. It has to exist already."
}

variable "client" {
  type = object({
    name          = string
    redirect_uris = list(string)
    jwks          = optional(string)
  })
  default     = null
  description = "The client that people sign in to. With jwks, its public keys as a JWK Set in JSON, it signs in with a key of its own. Without them it uses PKCE only."
}

variable "api" {
  type = object({
    identifier             = string
    name                   = string
    scopes                 = optional(list(string), [])
    mcp_server             = optional(bool, false)
    requires_tenant        = optional(bool, true)
    entitlement_namespaces = optional(list(string), [])
  })
  default     = null
  description = "The API of the product. Its tokens always speak for a customer, unless requires_tenant is false. Tokens carry the permissions of the namespaces in entitlement_namespaces."
}

variable "permissions" {
  type        = map(string)
  default     = {}
  description = "What people can be allowed to do, as namespace:action, each with a description."
}

variable "roles" {
  type = map(object({
    description = optional(string)
    permissions = list(string)
  }))
  default     = {}
  description = "The roles that people can hold at a customer, each with permissions from the variable permissions."

  validation {
    condition     = alltrue([for role in var.roles : alltrue([for name in role.permissions : contains(keys(var.permissions), name)])])
    error_message = "A role has a permission that is not in permissions."
  }
}

variable "security" {
  type = object({
    attack_mode     = optional(string)
    bot_protection  = optional(string)
    second_detector = optional(string)
    web_origins     = optional(set(string))
    dlp             = optional(map(string))
    read_images     = optional(bool)
  })
  default     = null
  description = "The security settings of the application. What is left out stays as it is in the console."

  validation {
    condition = alltrue([
      for kind in keys(try(var.security.dlp, null) == null ? {} : var.security.dlp) :
      contains(["payment_card", "iban", "private_key", "api_key", "jwt", "email", "phone", "person_name", "postal_address"], kind)
    ])
    error_message = "The kinds of data in dlp are payment_card, iban, private_key, api_key, jwt, email, phone, person_name and postal_address."
  }
}

variable "domain" {
  type = object({
    name  = string
    stage = optional(string, "added")
  })
  default     = null
  description = "An own domain for sign-in, such as auth.example.com. The stage is added, verified after the DNS records exist, or used, which moves the application there."

  validation {
    condition     = var.domain == null ? true : contains(["added", "verified", "used"], var.domain.stage)
    error_message = "The stage of the domain is added, verified or used."
  }
}

variable "domain_records_created" {
  type        = any
  default     = null
  description = "Anything that is known only after the records in domain_records exist, such as the IDs of these records. The domain is verified after it."
}

variable "customers" {
  type = map(object({
    name              = string
    allowed_resources = optional(set(string))
    sso = optional(object({
      protocol              = optional(string, "oidc")
      issuer                = optional(string)
      client_id             = optional(string)
      client_secret_version = optional(string)
      metadata_url          = optional(string)
      metadata              = optional(string)
      domains               = set(string)
      verify_domains        = optional(bool, false)
      required              = optional(bool, false)
      create_users          = optional(bool, true)
    }))
  }))
  default     = {}
  description = "The customers, by their short name. With sso, the people of the customer sign in with the provider of their company. Set verify_domains after the customer has published the DNS records."
}

variable "client_secrets" {
  type        = map(string)
  default     = {}
  sensitive   = true
  ephemeral   = true
  description = "The client secrets from the providers of the customers, by the short name of the customer. They are not stored. A secret is sent when client_secret_version of the customer changes."

  validation {
    condition     = alltrue([for name in keys(var.client_secrets) : contains(keys(var.customers), name)])
    error_message = "A name in client_secrets is not in customers."
  }
}
