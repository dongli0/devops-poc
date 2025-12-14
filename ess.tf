# ESS: App scaling group + scaling config + alarms (CPU + Memory)
resource "alicloud_ess_scaling_group" "app" {
  scaling_group_name = "${var.name}-asg"
  min_size           = 1
  max_size           = 2
  default_cooldown   = 60
  vswitch_ids        = [for v in alicloud_vswitch.this : v.id]
  removal_policies   = ["OldestInstance"]
}

resource "alicloud_ess_scaling_configuration" "app" {
  scaling_group_id  = alicloud_ess_scaling_group.app.id
  image_id          = data.alicloud_images.linux.images[0].id
  instance_type     = var.app_instance_type
  security_group_id = alicloud_security_group.app_sg.id

  user_data    = base64encode(local.user_data)
  force_delete = true
  active       = true
  enable       = true
}

# Attach ASG instances to ALB server group
resource "alicloud_ess_alb_server_group_attachment" "app_to_alb" {
  scaling_group_id    = alicloud_ess_scaling_configuration.app.scaling_group_id
  alb_server_group_id = alicloud_alb_server_group.app_sg.id
  port                = var.app_port
  weight              = 100
  force_attach        = true
}

resource "alicloud_ess_scaling_rule" "scale_out_to_2" {
  scaling_group_id   = alicloud_ess_scaling_group.app.id
  scaling_rule_name  = "${var.name}-scaleout"
  adjustment_type    = "TotalCapacity"
  adjustment_value   = 2
  cooldown           = 60
}

resource "alicloud_ess_scaling_rule" "scale_in_to_1" {
  scaling_group_id   = alicloud_ess_scaling_group.app.id
  scaling_rule_name  = "${var.name}-scalein"
  adjustment_type    = "TotalCapacity"
  adjustment_value   = 1
  cooldown           = 120
}

resource "alicloud_ess_alarm" "cpu_high" {
  name                = "${var.name}-cpu-high"
  scaling_group_id    = alicloud_ess_scaling_group.app.id
  alarm_actions       = [alicloud_ess_scaling_rule.scale_out_to_2.ari]
  metric_type         = "system"
  metric_name         = "CpuUtilization"
  statistics          = "Average"
  period              = 300
  threshold           = 70
  comparison_operator = ">="
  evaluation_count    = 2
}

resource "alicloud_ess_alarm" "mem_high" {
  name                = "${var.name}-mem-high"
  scaling_group_id    = alicloud_ess_scaling_group.app.id
  alarm_actions       = [alicloud_ess_scaling_rule.scale_out_to_2.ari]
  metric_type         = "system"
  metric_name         = "MemoryUtilization"
  statistics          = "Average"
  period              = 300
  threshold           = 75
  comparison_operator = ">="
  evaluation_count    = 2
}

resource "alicloud_ess_alarm" "cpu_low" {
  name                = "${var.name}-cpu-low"
  scaling_group_id    = alicloud_ess_scaling_group.app.id
  alarm_actions       = [alicloud_ess_scaling_rule.scale_in_to_1.ari]
  metric_type         = "system"
  metric_name         = "CpuUtilization"
  statistics          = "Average"
  period              = 300
  threshold           = 20
  comparison_operator = "<="
  evaluation_count    = 4
}

