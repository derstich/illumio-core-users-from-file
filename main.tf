provider "illumio-core" {
  pce_host     = var.pce_host
  org_id       = var.org_id
  console_host = var.console_host
  # Credentials (Owner role in the Console) come from the environment:
  # ILLUMIO_API_KEY_USERNAME / ILLUMIO_API_KEY_SECRET
}

# Users come from var.users (HCL) and/or var.users_csv_file (CSV), keyed by
# e-mail address (case-insensitive). On duplicates the HCL entry wins.
locals {
  csv_rows = var.users_csv_file != null ? csvdecode(file(var.users_csv_file)) : []

  csv_users = {
    for r in local.csv_rows : lower(trimspace(r.email)) => {
      first_name = trimspace(r.first_name)
      last_name  = trimspace(r.last_name)
      type       = trimspace(lookup(r, "type", "")) != "" ? trimspace(r.type) : var.default_user_type
      locked     = false
      roles      = [for id in split(";", r.roles) : { role = trimspace(id), scope = [] } if trimspace(id) != ""]
    }
  }

  hcl_users = { for email, u in var.users : lower(trimspace(email)) => u }

  all_users = merge(local.csv_users, local.hcl_users)
}

resource "illumio-core_console_user" "this" {
  for_each = local.all_users

  email      = each.key
  first_name = each.value.first_name
  last_name  = each.value.last_name
  type       = each.value.type
  locked     = each.value.locked

  dynamic "roles_and_scopes" {
    for_each = each.value.roles
    content {
      role_id = roles_and_scopes.value.role
      dynamic "scope" {
        for_each = roles_and_scopes.value.scope
        content {
          type  = scope.value.type
          value = scope.value.value
        }
      }
    }
  }

  lifecycle {
    precondition {
      condition     = length(each.value.roles) > 0
      error_message = "User ${each.key} needs at least one role."
    }
  }
}
