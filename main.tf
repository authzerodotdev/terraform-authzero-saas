locals {
  connections = { for name, customer in var.customers : name => customer.sso if customer.sso != null }

  customer_domains = merge([
    for name, sso in local.connections : {
      for domain in sso.domains : "${name}/${domain}" => { customer = name, domain = domain } if sso.verify_domains
    }
  ]...)

  stages = { added = 1, verified = 2, used = 3 }
  stage  = var.domain == null ? 0 : lookup(local.stages, var.domain.stage, 0)
}

resource "authzero_client" "this" {
  count = var.client == null ? 0 : 1

  application                = var.application
  name                       = var.client.name
  redirect_uris              = var.client.redirect_uris
  grant_types                = ["authorization_code", "refresh_token"]
  token_endpoint_auth_method = var.client.jwks == null ? "none" : "private_key_jwt"
  jwks                       = var.client.jwks
}

resource "authzero_api" "this" {
  count = var.api == null ? 0 : 1

  application            = var.application
  identifier             = var.api.identifier
  name                   = var.api.name
  scopes                 = var.api.scopes
  mcp_server             = var.api.mcp_server
  requires_tenant        = var.api.requires_tenant
  entitlement_namespaces = var.api.entitlement_namespaces
}

resource "authzero_permission" "this" {
  for_each = var.permissions

  application = var.application
  name        = each.key
  description = each.value
}

resource "authzero_role" "this" {
  for_each = var.roles

  application = var.application
  name        = each.key
  description = each.value.description
  permissions = [for name in each.value.permissions : authzero_permission.this[name].name]
}

resource "authzero_security_settings" "this" {
  count = var.security == null ? 0 : 1

  application     = var.application
  attack_mode     = var.security.attack_mode
  bot_protection  = var.security.bot_protection
  second_detector = var.security.second_detector
  web_origins     = var.security.web_origins
  dlp             = var.security.dlp
  read_images     = var.security.read_images
}

resource "authzero_domain" "this" {
  count = local.stage >= local.stages.added ? 1 : 0

  application = var.application
  domain      = var.domain.name
}

resource "authzero_domain_verification" "this" {
  count = local.stage >= local.stages.verified ? 1 : 0

  application = var.application
  domain      = authzero_domain.this[0].domain
  depends_on  = [var.domain_records_created]
}

resource "authzero_application_address" "this" {
  count = local.stage >= local.stages.used ? 1 : 0

  application = var.application
  host        = authzero_domain_verification.this[0].domain
}

resource "authzero_tenant" "this" {
  for_each = var.customers

  application       = var.application
  name              = each.key
  display_name      = each.value.name
  allowed_resources = each.value.allowed_resources
}

resource "authzero_sso_connection" "this" {
  for_each = local.connections

  application           = var.application
  name                  = var.customers[each.key].name
  tenant_id             = authzero_tenant.this[each.key].id
  protocol              = each.value.protocol
  issuer                = each.value.issuer
  client_id             = each.value.client_id
  client_secret         = lookup(var.client_secrets, each.key, null)
  client_secret_version = each.value.client_secret_version
  metadata_url          = each.value.metadata_url
  metadata              = each.value.metadata
  domains               = each.value.domains
  required              = each.value.required
  create_users          = each.value.create_users
}

resource "authzero_sso_domain_verification" "this" {
  for_each = local.customer_domains

  application   = var.application
  connection_id = authzero_sso_connection.this[each.value.customer].id
  domain        = each.value.domain
}
