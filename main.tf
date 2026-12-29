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

resource "authzero_application" "this" {
  count = var.application == null ? 0 : 1

  tenant                     = var.tenant
  name                       = var.application.name
  redirect_uris              = var.application.redirect_uris
  grant_types                = ["authorization_code", "refresh_token"]
  token_endpoint_auth_method = var.application.jwks == null ? "none" : "private_key_jwt"
  jwks                       = var.application.jwks
}

resource "authzero_api" "this" {
  count = var.api == null ? 0 : 1

  tenant                 = var.tenant
  identifier             = var.api.identifier
  name                   = var.api.name
  scopes                 = var.api.scopes
  mcp_server             = var.api.mcp_server
  requires_organization  = var.api.requires_organization
  entitlement_namespaces = var.api.entitlement_namespaces
}

resource "authzero_permission" "this" {
  for_each = var.permissions

  tenant      = var.tenant
  name        = each.key
  description = each.value
}

resource "authzero_role" "this" {
  for_each = var.roles

  tenant      = var.tenant
  name        = each.key
  description = each.value.description
  permissions = [for name in each.value.permissions : authzero_permission.this[name].name]
}

resource "authzero_security_settings" "this" {
  count = var.security == null ? 0 : 1

  tenant          = var.tenant
  attack_mode     = var.security.attack_mode
  bot_protection  = var.security.bot_protection
  second_detector = var.security.second_detector
  web_origins     = var.security.web_origins
  dlp             = var.security.dlp
  read_images     = var.security.read_images
}

resource "authzero_domain" "this" {
  count = local.stage >= local.stages.added ? 1 : 0

  tenant = var.tenant
  domain = var.domain.name
}

resource "authzero_domain_verification" "this" {
  count = local.stage >= local.stages.verified ? 1 : 0

  tenant     = var.tenant
  domain     = authzero_domain.this[0].domain
  depends_on = [var.domain_records_created]
}

resource "authzero_tenant_address" "this" {
  count = local.stage >= local.stages.used ? 1 : 0

  tenant = var.tenant
  host   = authzero_domain_verification.this[0].domain
}

resource "authzero_organization" "this" {
  for_each = var.customers

  tenant            = var.tenant
  name              = each.key
  display_name      = each.value.name
  allowed_resources = each.value.allowed_resources
}

resource "authzero_sso_connection" "this" {
  for_each = local.connections

  tenant                = var.tenant
  name                  = var.customers[each.key].name
  organization_id       = authzero_organization.this[each.key].id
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

  tenant        = var.tenant
  connection_id = authzero_sso_connection.this[each.value.customer].id
  domain        = each.value.domain
}
