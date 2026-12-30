<a href="https://authzero.dev"><picture><source media="(prefers-color-scheme: dark)" srcset="https://raw.githubusercontent.com/authzerodotdev/authzerodotdev/main/logo-light.png"><img src="https://raw.githubusercontent.com/authzerodotdev/authzerodotdev/main/logo-dark.png" alt="AuthZero" width="228"></picture></a>

# Starter module for a product with business customers

Sets up the sign-in of a product in one tenant of AuthZero: the application, its API, permissions and roles, the security settings, an own domain, and one organization with single sign-on for each customer.

```hcl
module "saas" {
  source  = "authzerodotdev/saas/authzero"
  version = "~> 0.3"
  tenant  = "production"

  application = {
    name          = "Orders"
    redirect_uris = ["https://app.example.com/callback"]
  }

  permissions = { "orders:read" = "See orders" }
  roles       = { viewer = { permissions = ["orders:read"] } }

  customers = {
    example-company = { name = "Example company" }
  }
}
```

Only `tenant` is required. A part that is left out is not created. [examples/complete](examples/complete/main.tf) uses every part.

It needs Terraform 1.11 or OpenTofu 1.11, or a later one. It uses only public resources of the provider, so copy the folder and change what you want.

## Variables

| Name | What it does |
|---|---|
| `tenant` | The name of the tenant. It has to exist already |
| `application` | The application that people sign in to. With `jwks` it signs in with a key of its own, otherwise with PKCE only |
| `api` | The API. Its tokens always speak for a customer, unless `requires_organization` is `false`. Set `mcp_server` if it is an MCP server |
| `permissions` | `namespace:action` and a description |
| `roles` | Names of roles, each with permissions from `permissions` |
| `security` | `attack_mode`, `bot_protection`, `second_detector`, `web_origins`, `dlp` and `read_images`. What is left out stays as it is in the console |
| `domain` | `name`, and `stage`: `added`, `verified` or `used` |
| `domain_records_created` | Anything that is known only after the DNS records exist. The domain is verified after it |
| `customers` | The customers by their short name, each with an optional `sso` |
| `client_secrets` | The client secrets from the providers of the customers, by the same name. They are not stored |

## Outputs

| Name | What it holds |
|---|---|
| `client_id` | The client ID of the application |
| `issuer` | The issuer, after the tenant has moved to its own domain |
| `domain_records` | The TXT and CNAME record of the own domain |
| `customers` | For each customer `organization_id`, `connection_id`, `redirect_uri`, `entity_id` and `domain_records` |

## Good to know

- **A misspelled setting inside an object is ignored.** Terraform drops names that it does not know, such as `requierd = true`. Read the plan.
- **`client_secrets` is needed for the plan and for `apply`.** A saved plan does not hold them.
- **The short name of a customer is its key.** Without a `moved` block for its organization and its connection, another short name deletes the customer and creates a new one.
- **`domain` needs a service client with the role `tenant_owner`.** For everything else `tenant_admin` is enough.
- **Removing `security` or going back from the stage `used` changes nothing in AuthZero.** The settings and the address stay.
- **For production, add `prevent_destroy` in your copy** to `authzero_application` and `authzero_sso_connection`. A variable cannot set it.

The scenarios are in [saas_module.feature](../../provider/features/saas_module.feature). They run with `make test/terraform`.

The [guide](https://developers.authzero.dev/terraform) goes through all of it step by step. The license is [Apache 2.0](LICENSE).
