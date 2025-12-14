# ALB + Server Group + Listener(HTTPS)
resource "alicloud_alb_load_balancer" "this" {
  vpc_id                 = alicloud_vpc.this.id
  address_type           = "Internet"
  address_allocated_mode = "Fixed"
  load_balancer_name     = "${var.name}-alb"
  load_balancer_edition  = "Standard"

  load_balancer_billing_config {
    pay_type = "PayAsYouGo"
  }

  zone_mappings {
    vswitch_id = alicloud_vswitch.this[0].id
    zone_id    = alicloud_vswitch.this[0].zone_id
  }
  zone_mappings {
    vswitch_id = alicloud_vswitch.this[1].id
    zone_id    = alicloud_vswitch.this[1].zone_id
  }
}

resource "alicloud_alb_load_balancer_security_group_attachment" "this" {
  load_balancer_id  = alicloud_alb_load_balancer.this.id
  security_group_id = alicloud_security_group.alb_sg.id
}

resource "alicloud_alb_server_group" "app_sg" {
  protocol          = "HTTP"
  vpc_id            = alicloud_vpc.this.id
  server_group_name = "${var.name}-app-srvgrp"

  health_check_config {
    health_check_enabled  = true
    health_check_protocol = "HTTP"
    health_check_path     = "/health"
  }

  sticky_session_config {
    sticky_session_enabled = false
  }
}

resource "alicloud_alb_listener" "http" {
  load_balancer_id     = alicloud_alb_load_balancer.this.id
  listener_protocol    = "HTTP"
  listener_port        = 8080
  listener_description = "${var.name}-http"

  # certificates {
  #   certificate_id = var.alb_certificate_id
  # }

  default_actions {
    type = "ForwardGroup"
    forward_group_config {
      server_group_tuples {
        server_group_id = alicloud_alb_server_group.app_sg.id
      }
    }
  }
}

# ALB Listener ACL whitelist (commented out because ALB with security group doesn't support ACL)
# When ALB is attached to a security group, ACL attachments are not supported.
# Access control is handled by security group rules instead (see security_groups.tf).
#
# resource "alicloud_alb_acl" "allowlist" {
#   acl_name = "${var.name}-allowlist"
# }
#
# resource "alicloud_alb_acl_entry_attachment" "allowlist_entries" {
#   for_each    = toset(var.inbound_allowlist)
#   acl_id      = alicloud_alb_acl.allowlist.id
#   entry       = each.value
#   description = "allow"
# }
#
# resource "alicloud_alb_listener_acl_attachment" "http_whitelist" {
#   listener_id = alicloud_alb_listener.http.id
#   acl_id      = alicloud_alb_acl.allowlist.id
#   acl_type    = "White"
# }

