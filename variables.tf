variable "region" {
  type = string
  default = "cn-beijing"
}

variable "name" {
  type    = string
  default = "poc-devops"
}

variable "vpc_cidr" {
  type    = string
  default = "10.10.0.0/16"
}

# Exactly 3 vSwitches (as requested)
variable "vswitch_cidrs" {
  type    = list(string)
  default = ["10.10.1.0/24", "10.10.2.0/24", "10.10.3.0/24"]
}

# Finite allowlist for inbound
variable "inbound_allowlist" {
  type    = list(string)
  default = ["203.0.113.10/32", "198.51.100.0/24"]
}

variable "app_port" {
  type    = number
  default = 8080
}

variable "mysql_port" {
  type    = number
  default = 3306
}

# Certificate already uploaded to SSL Certificates Service (CAS)
# variable "alb_certificate_id" {
#   type = string
# }

# Outbound domains that must be reachable
variable "bootstrap_repo_domain" {
  type    = string
  default = "example.com"
}

variable "daily_call_domain" {
  type    = string
  default = "secureweb.com"
}

# Instance shapes are left as inputs for the POC
variable "app_instance_type" {
  type    = string
  default = "ecs.c6.large"
}

variable "mysql_instance_type" {
  type    = string
  default = "ecs.c6.large"
}

