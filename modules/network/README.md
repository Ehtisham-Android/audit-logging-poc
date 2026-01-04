# Network Module

A cloud-agnostic Terraform module for creating VPC/VNet infrastructure with public and private subnets, NAT Gateway support, and Kubernetes-ready outputs.

## Overview

This module abstracts network creation across multiple cloud providers (AWS, Azure, On-Prem) by using variables and placeholders. Provider-specific implementations should be injected through module composition or by passing provider-specific resource types and configurations.

## Features

- **Cloud-Agnostic Design**: Works with AWS, Azure, and On-Prem through variable injection
- **Public and Private Subnets**: Supports both subnet types with configurable CIDR blocks
- **NAT Gateway Support**: Optional NAT Gateway for private subnet outbound access
- **Kubernetes-Ready**: Exposes subnet IDs and CIDR ranges required by Kubernetes
- **Flexible Configuration**: Supports multiple availability zones and custom tagging

## Usage

### Basic Example

```hcl
module "network" {
  source = "./modules/network"

  name_prefix = "prod"
  vpc_cidr    = "10.0.0.0/16"

  availability_zones = ["us-east-1a", "us-east-1b", "us-east-1c"]

  public_subnet_cidrs = [
    "10.0.1.0/24",
    "10.0.2.0/24",
    "10.0.3.0/24"
  ]

  private_subnet_cidrs = [
    "10.0.11.0/24",
    "10.0.12.0/24",
    "10.0.13.0/24"
  ]

  enable_nat_gateway = true

  tags = {
    Environment = "production"
    Team        = "platform"
  }
}
```

### With Provider-Specific Resources

This module is designed to work with provider-specific modules. For example, with AWS:

```hcl
# In a provider-specific wrapper module
module "aws_network" {
  source = "../network"

  name_prefix = "prod"
  vpc_cidr    = "10.0.0.0/16"
  # ... other variables ...

  # Inject AWS-specific resource types
  vpc_resource_type              = "aws_vpc"
  subnet_resource_type           = "aws_subnet"
  nat_gateway_resource_type      = "aws_nat_gateway"
  internet_gateway_resource_type = "aws_internet_gateway"
  route_table_resource_type      = "aws_route_table"
}
```

## Requirements

- Terraform >= 1.6
- Provider-specific modules or resources for actual infrastructure creation

## Inputs

| Name | Description | Type | Default | Required |
|------|-------------|------|---------|----------|
| `name_prefix` | Prefix for all resource names | `string` | n/a | yes |
| `vpc_cidr` | CIDR block for the VPC/VNet | `string` | n/a | yes |
| `availability_zones` | List of availability zones for subnet placement | `list(string)` | `[]` | no |
| `public_subnet_cidrs` | CIDR blocks for public subnets | `list(string)` | `[]` | no |
| `private_subnet_cidrs` | CIDR blocks for private subnets | `list(string)` | `[]` | no |
| `enable_nat_gateway` | Enable NAT Gateway for private subnet outbound access | `bool` | `true` | no |
| `enable_dns_hostnames` | Enable DNS hostnames in VPC/VNet | `bool` | `true` | no |
| `enable_dns_support` | Enable DNS support in VPC/VNet | `bool` | `true` | no |
| `tags` | Map of tags to apply to all resources | `map(string)` | `{}` | no |
| `vpc_resource_type` | Provider-specific resource type for VPC/VNet | `string` | `""` | no |
| `subnet_resource_type` | Provider-specific resource type for subnets | `string` | `""` | no |
| `nat_gateway_resource_type` | Provider-specific resource type for NAT Gateway | `string` | `""` | no |
| `internet_gateway_resource_type` | Provider-specific resource type for Internet Gateway | `string` | `""` | no |
| `route_table_resource_type` | Provider-specific resource type for route tables | `string` | `""` | no |
| `vpc_provider_config` | Provider-specific configuration map for VPC/VNet | `map(any)` | `{}` | no |
| `subnet_provider_config` | Provider-specific configuration map for subnets | `map(any)` | `{}` | no |
| `nat_gateway_provider_config` | Provider-specific configuration map for NAT Gateway | `map(any)` | `{}` | no |
| `internet_gateway_provider_config` | Provider-specific configuration map for Internet Gateway | `map(any)` | `{}` | no |
| `route_table_provider_config` | Provider-specific configuration map for route tables | `map(any)` | `{}` | no |

## Outputs

| Name | Description |
|------|-------------|
| `vpc_id` | ID of the VPC/VNet |
| `vpc_cidr_block` | CIDR block of the VPC/VNet |
| `public_subnet_ids` | List of public subnet IDs (required by Kubernetes for load balancers) |
| `private_subnet_ids` | List of private subnet IDs (required by Kubernetes for node groups) |
| `public_subnet_cidrs` | List of public subnet CIDR blocks |
| `private_subnet_cidrs` | List of private subnet CIDR blocks |
| `all_subnet_ids` | Combined list of all subnet IDs (public and private) for Kubernetes |
| `all_subnet_cidrs` | Combined list of all subnet CIDR blocks |
| `nat_gateway_ids` | List of NAT Gateway IDs (if enabled) |
| `nat_gateway_enabled` | Whether NAT Gateway is enabled |
| `kubernetes_network_config` | Network configuration map for Kubernetes integration |
| `availability_zones` | List of availability zones used for subnets |

## Kubernetes Integration

This module is designed to work seamlessly with Kubernetes. The outputs provide all necessary network information:

- **Subnet IDs**: Required for EKS node groups, AKS node pools, or on-prem Kubernetes node configuration
- **CIDR Ranges**: Used for pod networking, service CIDR configuration, and network policies
- **VPC ID**: Required for cluster creation and security group associations

Example usage with Kubernetes:

```hcl
module "network" {
  source = "./modules/network"
  # ... configuration ...
}

# Use outputs for Kubernetes cluster
resource "kubernetes_cluster" "main" {
  # ...
  subnet_ids = module.network.private_subnet_ids
  vpc_id     = module.network.vpc_id
}
```

## Architecture

The module creates the following network components:

1. **VPC/VNet**: Main network container
2. **Public Subnets**: Internet-facing subnets with direct internet access
3. **Private Subnets**: Internal subnets with optional NAT Gateway for outbound access
4. **Internet Gateway**: Provides internet access for public subnets
5. **NAT Gateway**: Provides outbound internet access for private subnets (optional)
6. **Route Tables**: Routes traffic appropriately for public and private subnets

## Design Decisions

- **Cloud-Agnostic**: Uses placeholders and variables to abstract provider differences
- **Flexible**: Supports any number of availability zones and subnets
- **Production-Ready**: Includes DNS support, tagging, and security best practices
- **Kubernetes-First**: Outputs are structured for Kubernetes integration

## Notes

- This module uses `null_resource` placeholders when provider-specific resource types are not provided
- For production use, create provider-specific wrapper modules that inject actual provider resources
- The module assumes subnet CIDR blocks are provided and match the number of availability zones
- NAT Gateway is optional but recommended for private subnets requiring outbound internet access

## License

This module is part of a portable, cloud-agnostic observability and audit platform.

