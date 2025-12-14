# Altium DevOps POC

## 使用说明


## 前置要求

1. **Terraform**：版本 >= 1.5.0
2. **阿里云账号**：需要有效的访问密钥
3. **Provider 版本**：aliyun/alicloud >= 1.226.0

## 快速开始

### 1. 环境配置

配置阿里云访问密钥：

```bash
export ALICLOUD_ACCESS_KEY="your_access_key"
export ALICLOUD_SECRET_KEY="your_secret_key"
export ALICLOUD_REGION="cn-beijing"  # 可选
```

### 2. 初始化 Terraform

```bash
terraform init
```

如果资源已经存在于阿里云中，需要先将现有资源导入到 Terraform 状态中：

```bash
# 导入示例
terraform import alicloud_vpc.this <vpc_id>
terraform import alicloud_vswitch.this[0] <vswitch_id>
# ... 其他资源
```

**重要提示**：必须先执行 import 操作，然后才能执行 plan 操作。

### 5. 查看执行计划

```bash
terraform plan
```

### 基本命令

```bash
# 初始化
terraform init

1. **`ErrorParametersNewOrder`**：NAT 防火墙策略的 `new_order` 必须从1开始连续递增
2. **`OperationDenied.LoadBalancerJoinedSecurityGroupNotSupportAcl`**：ALB 关联安全组后不支持 ACL
3. **索引越界错误**：确保可用区数量与配置匹配

### 清理资源

```bash
terraform destroy
```
