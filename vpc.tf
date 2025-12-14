# Network: VPC + 3 vSwitches
resource "alicloud_vpc" "this" {
  vpc_name   = var.name
  cidr_block = var.vpc_cidr
}
data "alicloud_zones" "ecs_ok" {
  available_resource_creation = "VSwitch"
  available_instance_type     = var.app_instance_type
}

locals {
  all_zone_ids = [for z in data.alicloud_zones.ecs_ok.zones : z.id]
  zone_ids     = slice(local.all_zone_ids, 0, min(length(local.all_zone_ids), 3))
}

resource "alicloud_vswitch" "this" {
  count      = length(local.zone_ids)
  vpc_id     = alicloud_vpc.this.id
  zone_id    = local.zone_ids[count.index]
  cidr_block = var.vswitch_cidrs[count.index]
  vswitch_name = "${var.name}-vsw-${count.index + 1}"
}


