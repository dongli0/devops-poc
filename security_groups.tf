# Security Groups
resource "alicloud_security_group" "alb_sg" {
  security_group_name = "${var.name}-alb-sg"
  vpc_id              = alicloud_vpc.this.id
}

resource "alicloud_security_group" "app_sg" {
  security_group_name = "${var.name}-app-sg"
  vpc_id              = alicloud_vpc.this.id
}

resource "alicloud_security_group" "db_sg" {
  security_group_name = "${var.name}-db-sg"
  vpc_id              = alicloud_vpc.this.id
}

# ALB inbound only from allowlist on 443
resource "alicloud_security_group_rule" "alb_ingress_443" {
  for_each          = toset(var.inbound_allowlist)
  type              = "ingress"
  ip_protocol       = "tcp"
  nic_type          = "intranet"
  policy            = "accept"
  port_range        = "443/443"
  priority          = 1
  security_group_id = alicloud_security_group.alb_sg.id
  cidr_ip           = each.value
}

# ALB to backends (within VPC) - allow egress to VPC CIDR
resource "alicloud_security_group_rule" "alb_egress_vpc" {
  type              = "egress"
  ip_protocol       = "all"
  nic_type          = "intranet"
  policy            = "accept"
  port_range        = "-1/-1"
  priority          = 1
  security_group_id = alicloud_security_group.alb_sg.id
  cidr_ip           = var.vpc_cidr
}

# App inbound only from ALB SG
resource "alicloud_security_group_rule" "app_ingress_from_alb" {
  type                     = "ingress"
  ip_protocol              = "tcp"
  nic_type                 = "intranet"
  policy                   = "accept"
  port_range               = "${var.app_port}/${var.app_port}"
  priority                 = 1
  security_group_id        = alicloud_security_group.app_sg.id
  source_security_group_id = alicloud_security_group.alb_sg.id
}

# DB inbound only from App SG
resource "alicloud_security_group_rule" "db_ingress_from_app" {
  type                     = "ingress"
  ip_protocol              = "tcp"
  nic_type                 = "intranet"
  policy                   = "accept"
  port_range               = "${var.mysql_port}/${var.mysql_port}"
  priority                 = 1
  security_group_id        = alicloud_security_group.db_sg.id
  source_security_group_id = alicloud_security_group.app_sg.id
}

# App egress is constrained by port here; domain enforcement is done by NAT Firewall policies.
resource "alicloud_security_group_rule" "app_egress_https" {
  type              = "egress"
  ip_protocol       = "tcp"
  nic_type          = "intranet"
  policy            = "accept"
  port_range        = "443/443"
  priority          = 1
  security_group_id = alicloud_security_group.app_sg.id
  cidr_ip           = "0.0.0.0/0"
}

resource "alicloud_security_group_rule" "app_egress_http" {
  type              = "egress"
  ip_protocol       = "tcp"
  nic_type          = "intranet"
  policy            = "accept"
  port_range        = "80/80"
  priority          = 1
  security_group_id = alicloud_security_group.app_sg.id
  cidr_ip           = "0.0.0.0/0"
}

resource "alicloud_security_group_rule" "app_egress_dns_udp" {
  type              = "egress"
  ip_protocol       = "udp"
  nic_type          = "intranet"
  policy            = "accept"
  port_range        = "53/53"
  priority          = 1
  security_group_id = alicloud_security_group.app_sg.id
  cidr_ip           = "0.0.0.0/0"
}

resource "alicloud_security_group_rule" "app_egress_ntp" {
  type              = "egress"
  ip_protocol       = "udp"
  nic_type          = "intranet"
  policy            = "accept"
  port_range        = "123/123"
  priority          = 1
  security_group_id = alicloud_security_group.app_sg.id
  cidr_ip           = "0.0.0.0/0"
}

