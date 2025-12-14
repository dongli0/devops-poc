# MySQL ECS (standalone, private)
resource "alicloud_instance" "mysql" {
  instance_name     = "${var.name}-mysql"
  image_id          = data.alicloud_images.linux.images[0].id
  instance_type     = var.mysql_instance_type
  vswitch_id        = alicloud_vswitch.this[length(alicloud_vswitch.this) - 1].id
  security_groups   = [alicloud_security_group.db_sg.id]
  internet_max_bandwidth_out = 0
}

