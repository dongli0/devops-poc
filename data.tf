data "alicloud_alb_zones" "this" {}

data "alicloud_images" "linux" {
  owners       = "system"
  most_recent  = true
  name_regex   = "^ubuntu_22.*64"
  architecture = "x86_64"
}


