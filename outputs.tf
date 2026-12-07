output "users" {
  description = "Managed users: id, name, type"
  value = {
    for email, u in illumio-core_console_user.this : email => {
      id   = u.id
      name = "${u.first_name} ${u.last_name}"
      type = u.type
    }
  }
}
