# VPC/VNet Outputs
output "vpc_id" {
  description = "ID of the VPC/VNet"
  value       = local.vpc_id
}

output "vpc_cidr_block" {
  description = "CIDR block of the VPC/VNet"
  value       = var.vpc_cidr
}

# Subnet Outputs - Required by Kubernetes
output "public_subnet_ids" {
  description = "List of public subnet IDs (required by Kubernetes for load balancers)"
  value       = local.public_subnet_ids
}

output "private_subnet_ids" {
  description = "List of private subnet IDs (required by Kubernetes for node groups)"
  value       = local.private_subnet_ids
}

output "public_subnet_cidrs" {
  description = "List of public subnet CIDR blocks"
  value       = var.public_subnet_cidrs
}

output "private_subnet_cidrs" {
  description = "List of private subnet CIDR blocks"
  value       = var.private_subnet_cidrs
}

# Combined subnet outputs for Kubernetes convenience
output "all_subnet_ids" {
  description = "Combined list of all subnet IDs (public and private) for Kubernetes"
  value       = concat(local.public_subnet_ids, local.private_subnet_ids)
}

output "all_subnet_cidrs" {
  description = "Combined list of all subnet CIDR blocks"
  value       = concat(var.public_subnet_cidrs, var.private_subnet_cidrs)
}

# NAT Gateway Outputs
output "nat_gateway_ids" {
  description = "List of NAT Gateway IDs (if enabled)"
  value       = local.nat_gateway_ids
}

output "nat_gateway_enabled" {
  description = "Whether NAT Gateway is enabled"
  value       = var.enable_nat_gateway
}

# Network Configuration for Kubernetes
output "kubernetes_network_config" {
  description = "Network configuration map for Kubernetes integration"
  value = {
    vpc_id              = local.vpc_id
    vpc_cidr            = var.vpc_cidr
    public_subnet_ids   = local.public_subnet_ids
    private_subnet_ids  = local.private_subnet_ids
    public_subnet_cidrs = var.public_subnet_cidrs
    private_subnet_cidrs = var.private_subnet_cidrs
    nat_enabled         = var.enable_nat_gateway
  }
}

# Availability Zone Outputs
output "availability_zones" {
  description = "List of availability zones used for subnets"
  value       = var.availability_zones
}

