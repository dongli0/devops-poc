# NAT Gateway + Cloud Firewall NAT Firewall for domain-based egress control
resource "alicloud_nat_gateway" "egress" {
  vpc_id           = alicloud_vpc.this.id
  vswitch_id       = alicloud_vswitch.this[0].id
  nat_gateway_name = "${var.name}-nat"
  payment_type     = "PayAsYouGo"
  nat_type         = "Enhanced"
  network_type     = "internet"
  eip_bind_mode    = "MULTI_BINDED"
}

resource "alicloud_eip_address" "egress" {
  address_name = "${var.name}-eip"
}

resource "alicloud_eip_association" "egress" {
  instance_id   = alicloud_nat_gateway.egress.id
  allocation_id = alicloud_eip_address.egress.id
  mode          = "NAT"
  instance_type = "Nat"
}

resource "alicloud_snat_entry" "snat" {
  count             = length(alicloud_vswitch.this)
  snat_table_id     = alicloud_nat_gateway.egress.snat_table_ids
  source_vswitch_id = alicloud_vswitch.this[count.index].id
  snat_ip           = alicloud_eip_address.egress.ip_address
}

# Cloud Firewall NAT Firewall (sits on the NAT gateway path)
resource "alicloud_cloud_firewall_nat_firewall" "this" {
  nat_gateway_id = alicloud_nat_gateway.egress.id

  nat_route_entry_list {
    nexthop_type     = "NatGateway"
    route_table_id   = alicloud_vpc.this.route_table_id
    nexthop_id       = alicloud_nat_gateway.egress.id
    destination_cidr = "0.0.0.0/0"
  }

  firewall_switch = "open"
  strict_mode     = "1"
  vswitch_auto    = "true"
  vswitch_cidr    = "10.10.250.0/24"
  vpc_id          = alicloud_vpc.this.id

  # Region code here follows the doc examples; adjust if your account uses a different region_no format.
  region_no  = var.region
  proxy_name = "${var.name}-natfw"
  lang       = "en"
}

# Port address books (avoid guessing dest_port formatting)
resource "alicloud_cloud_firewall_address_book" "ports_https" {
  group_name   = "${var.name}-ports-https"
  description  = "allow https"
  group_type   = "port"
  address_list = ["443/443"]
}

resource "alicloud_cloud_firewall_address_book" "ports_http_https" {
  group_name   = "${var.name}-ports-http-https"
  description  = "allow http and https"
  group_type   = "port"
  address_list = ["80/80", "443/443"]
}

resource "alicloud_cloud_firewall_address_book" "ports_dns" {
  group_name   = "${var.name}-ports-dns"
  description  = "allow dns"
  group_type   = "port"
  address_list = ["53/53"]
}

resource "alicloud_cloud_firewall_address_book" "ports_ntp" {
  group_name   = "${var.name}-ports-ntp"
  description  = "allow ntp"
  group_type   = "port"
  address_list = ["123/123"]
}

resource "alicloud_cloud_firewall_address_book" "ports_any" {
  group_name   = "${var.name}-ports-any"
  description  = "allow any port"
  group_type   = "port"
  address_list = ["1/65535"]
}

# Allow bootstrap repo (example.com) on 80/443
resource "alicloud_cloud_firewall_nat_firewall_control_policy" "allow_repo" {
  nat_gateway_id           = alicloud_nat_gateway.egress.id
  direction                = "out"
  new_order                = "1"
  acl_action               = "accept"
  application_name_list    = ["ANY"]
  description              = "allow bootstrap repo"
  ip_version               = "4"
  source_type              = "net"
  source                   = var.vpc_cidr
  destination_type         = "domain"
  destination              = var.bootstrap_repo_domain
  domain_resolve_type      = "0"
  proto                    = "TCP"
  dest_port_type           = "group"
  dest_port_group          = alicloud_cloud_firewall_address_book.ports_http_https.group_name
  release                  = "true"
}

# Allow daily outbound (secureweb.com) on 443
resource "alicloud_cloud_firewall_nat_firewall_control_policy" "allow_daily" {
  depends_on               = [alicloud_cloud_firewall_nat_firewall_control_policy.allow_repo]
  nat_gateway_id           = alicloud_nat_gateway.egress.id
  direction                = "out"
  new_order                = "2"
  acl_action               = "accept"
  application_name_list    = ["ANY"]
  description              = "allow daily https"
  ip_version               = "4"
  source_type              = "net"
  source                   = var.vpc_cidr
  destination_type         = "domain"
  destination              = var.daily_call_domain
  domain_resolve_type      = "0"
  proto                    = "TCP"
  dest_port_type           = "group"
  dest_port_group          = alicloud_cloud_firewall_address_book.ports_https.group_name
  release                  = "true"
}

# Allow DNS + NTP (POC-safe; in production, pin to your resolver/time source)
resource "alicloud_cloud_firewall_nat_firewall_control_policy" "allow_dns_udp" {
  depends_on            = [alicloud_cloud_firewall_nat_firewall_control_policy.allow_daily]
  nat_gateway_id        = alicloud_nat_gateway.egress.id
  direction             = "out"
  new_order             = "3"
  acl_action            = "accept"
  application_name_list = ["ANY"]
  description           = "allow dns udp"
  ip_version            = "4"
  source_type           = "net"
  source                = var.vpc_cidr
  destination_type      = "net"
  destination           = "0.0.0.0/0"
  proto                 = "UDP"
  dest_port_type        = "group"
  dest_port_group       = alicloud_cloud_firewall_address_book.ports_dns.group_name
  release               = "true"
}

resource "alicloud_cloud_firewall_nat_firewall_control_policy" "allow_dns_tcp" {
  depends_on            = [alicloud_cloud_firewall_nat_firewall_control_policy.allow_dns_udp]
  nat_gateway_id        = alicloud_nat_gateway.egress.id
  direction             = "out"
  new_order             = "4"
  acl_action            = "accept"
  application_name_list = ["ANY"]
  description           = "allow dns tcp"
  ip_version            = "4"
  source_type           = "net"
  source                = var.vpc_cidr
  destination_type      = "net"
  destination           = "0.0.0.0/0"
  proto                 = "TCP"
  dest_port_type        = "group"
  dest_port_group       = alicloud_cloud_firewall_address_book.ports_dns.group_name
  release               = "true"
}

resource "alicloud_cloud_firewall_nat_firewall_control_policy" "allow_ntp" {
  depends_on            = [alicloud_cloud_firewall_nat_firewall_control_policy.allow_dns_tcp]
  nat_gateway_id        = alicloud_nat_gateway.egress.id
  direction             = "out"
  new_order             = "5"
  acl_action            = "accept"
  application_name_list = ["ANY"]
  description           = "allow ntp"
  ip_version            = "4"
  source_type           = "net"
  source                = var.vpc_cidr
  destination_type      = "net"
  destination           = "0.0.0.0/0"
  proto                 = "UDP"
  dest_port_type        = "group"
  dest_port_group       = alicloud_cloud_firewall_address_book.ports_ntp.group_name
  release               = "true"
}

# Drop everything else (must be last)
resource "alicloud_cloud_firewall_nat_firewall_control_policy" "deny_all" {
  depends_on            = [alicloud_cloud_firewall_nat_firewall_control_policy.allow_ntp]
  nat_gateway_id        = alicloud_nat_gateway.egress.id
  direction             = "out"
  new_order             = "6"
  acl_action            = "drop"
  application_name_list = ["ANY"]
  description           = "deny all other egress"
  ip_version            = "4"
  source_type           = "net"
  source                = var.vpc_cidr
  destination_type      = "net"
  destination           = "0.0.0.0/0"
  proto                 = "ANY"
  dest_port_type        = "group"
  dest_port_group       = alicloud_cloud_firewall_address_book.ports_any.group_name
  release               = "true"
}

