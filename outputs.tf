output "client_id" {
  value       = one(authzero_application.this[*].client_id)
  description = "The client ID of the application."
}

output "issuer" {
  value       = one(authzero_tenant_address.this[*].issuer)
  description = "The issuer in the tokens, after the tenant has moved to its own domain."
}

output "domain_records" {
  value = local.stage == 0 ? {} : {
    proof   = { type = "TXT", name = authzero_domain.this[0].record_name, value = authzero_domain.this[0].record_value }
    address = { type = "CNAME", name = authzero_domain.this[0].domain, value = authzero_domain.this[0].target }
  }
  description = "The DNS records of the own domain. Create both."
}

output "customers" {
  value = {
    for name, organization in authzero_organization.this : name => {
      organization_id = organization.id
      connection_id   = try(authzero_sso_connection.this[name].id, null)
      redirect_uri    = try(authzero_sso_connection.this[name].redirect_uri, null)
      entity_id       = try(authzero_sso_connection.this[name].entity_id, null)
      domain_records = {
        for domain, record in try(authzero_sso_connection.this[name].domain_records, {}) :
        domain => { type = "TXT", name = record.record_name, value = record.record_value }
      }
    }
  }
  description = "For each customer the ID of its organization, and what its administrator needs: the address to register at the provider, and the DNS records of its domains."
}
