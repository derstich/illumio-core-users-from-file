# illumio-core-users-from-file

Create **multiple Illumio Console users from a file** (CSV and/or `terraform.tfvars`) with the
[`alexgoller/illumio-core`](https://registry.terraform.io/providers/alexgoller/illumio-core) provider (≥ 2.4),
and keep them in sync: changes in the file update the users, removing a line removes the user.

Companion project: [illumio-core-key-rotation](https://github.com/derstich/illumio-core-key-rotation)
(service accounts with rotating API keys).

## What it does

| Change in the input | Effect in the Console |
|---|---|
| Add a user | User is created. **Local** users receive an invitation e-mail. |
| Change `first_name`, `last_name`, `roles` or `locked` | User is updated in place |
| Change `type` (`local` ↔ `external`) | User is converted in place. Converting to `external` deletes their passkeys and API keys; converting to `local` sends an invitation. |
| Someone changes name or roles in the Console | Detected on the next `plan` and reverted on `apply` |
| **Remove a user from the input** | **The user is removed in the Console** |

Users are keyed by e-mail address (case-insensitive). The e-mail address can't be changed; changing it
removes the old user and creates a new one.

## Requirements

- Terraform ≥ 1.5
- An API key of a service account with the **Owner** role in the Illumio Console.

## Usage

```sh
cp terraform.tfvars.example terraform.tfvars   # pce_host, org_id, console_host, users and/or users_csv_file
export ILLUMIO_API_KEY_USERNAME=api_xxxxxxxxxxxxxxxxx
export ILLUMIO_API_KEY_SECRET=...

# The Console API answers parallel user creation with HTTP 500.
# Create users one at a time:
export TF_CLI_ARGS_apply="-parallelism=1"
export TF_CLI_ARGS_destroy="-parallelism=1"

terraform init
terraform plan      # always check what will be created, changed or REMOVED
terraform apply
terraform output users
```

### Input as CSV

```csv
email,first_name,last_name,roles,type
jane.doe@example.com,Jane,Doe,admin,
john.roe@example.com,John,Roe,policy_viewer;label_manager,
sso.user@example.com,Sso,User,auditor,external
```

- `roles`: role ids separated by `;`, unscoped. Scoped roles need the HCL input.
- `type`: optional, `local` (default, see `default_user_type`) or `external`.

```hcl
users_csv_file = "users.csv"
```

### Input as HCL

```hcl
users = {
  "jane.doe@example.com" = {
    first_name = "Jane"
    last_name  = "Doe"
    roles      = [{ role = "admin" }]
  }
  "app.owner@example.com" = {
    first_name = "App"
    last_name  = "Owner"
    roles = [{
      role  = "ruleset_manager"
      scope = [{ type = "label", value = "/orgs/1234567/labels/42" }]
    }]
  }
  "sso.user@example.com" = {
    first_name = "Sso"
    last_name  = "User"
    type       = "external"
    locked     = false
    roles      = [{ role = "auditor" }]
  }
}
```

CSV and HCL can be combined; for the same e-mail address the HCL entry wins.

Role ids differ per tenant (e.g. `viewer` vs. `read_only`); list them with the
`illumio-core_console_roles` data source.

## Good to know

- **Existing users are adopted**: if a user with the same e-mail already exists in the Console, the provider
  takes it over and updates it to match the input; no import needed. Removing it from the input later
  **removes that user** from the Console.
- Removed users stay in the Console as *deleted*; adding the same e-mail again restores them.
- `first_name` is used in the greeting of the invitation e-mail.

## Variables

| Name | Description |
|---|---|
| `pce_host` | PCE URL with port, e.g. `https://pce.example.com:443` |
| `org_id` | PCE organization id |
| `console_host` | Console URL of the tenant, `https://<subdomain>.illumio.ai` |
| `users` | Map e-mail → `{ first_name, last_name, type = "local", locked = false, roles = [{ role, scope = [{ type, value }] }] }` |
| `users_csv_file` | Optional path to a CSV file (columns above) |
| `default_user_type` | Type for CSV rows without a `type` value, default `local` |

## License

MIT – see [LICENSE](LICENSE).
