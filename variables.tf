variable "pce_host" {
  description = "PCE URL including port, e.g. https://pce.example.com:443"
  type        = string
}

variable "org_id" {
  description = "PCE organization id"
  type        = number
}

variable "console_host" {
  description = "Illumio Console URL of the tenant, e.g. https://<subdomain>.illumio.ai"
  type        = string
}

variable "users" {
  description = "Users keyed by e-mail address"
  type = map(object({
    first_name = string
    last_name  = string
    type       = optional(string, "local")
    locked     = optional(bool, false)
    roles = list(object({
      role  = string
      scope = optional(list(object({ type = string, value = string })), [])
    }))
  }))
  default = {}

  validation {
    condition     = alltrue([for u in values(var.users) : contains(["local", "external"], u.type)])
    error_message = "type must be \"local\" or \"external\"."
  }
  validation {
    condition     = alltrue([for u in values(var.users) : length(u.roles) > 0])
    error_message = "Every user needs at least one role."
  }
}

variable "users_csv_file" {
  description = "Optional CSV file with columns email,first_name,last_name,roles[,type]. roles: role ids separated by ';' (unscoped)."
  type        = string
  default     = null
}

variable "default_user_type" {
  description = "Type for CSV rows without a type value"
  type        = string
  default     = "local"
}
