terraform {
  required_providers {
    alicloud = {
      source  = "aliyun/alicloud"
      version = "= 1.265.0"
    }
  }
}


provider "alicloud" {
  region = var.region
}
