output "alb_dns_name" {
  value = alicloud_alb_load_balancer.this.dns_name
}

output "mysql_private_ip" {
  value = alicloud_instance.mysql.private_ip
}

