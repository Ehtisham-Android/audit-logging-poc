variable "name_prefix" {
  description = "Prefix for all resource names"
  type        = string
}

variable "vpc_cidr" {
  description = "CIDR block for the VPC/VNet (e.g., 10.0.0.0/16)"
  type        = string
  validation {
    condition     = can(cidrhost(var.vpc_cidr, 0))
    error_message = "vpc_cidr must be a valid CIDR block (e.g., 10.0.0.0/16)"
  }
}

variable "availability_zones" {
  description = "List of availability zones for subnet placement"
  type        = list(string)
  default     = []
}

variable "public_subnet_cidrs" {
  description = "CIDR blocks for public subnets (one per availability zone). Must be valid CIDR blocks within vpc_cidr."
  type        = list(string)
  default     = []
  validation {
    condition = alltrue([
      for cidr in var.public_subnet_cidrs : can(cidrhost(cidr, 0))
    ])
    error_message = "All public_subnet_cidrs must be valid CIDR blocks"
  }
}

variable "private_subnet_cidrs" {
  description = "CIDR blocks for private subnets (one per availability zone). Must be valid CIDR blocks within vpc_cidr."
  type        = list(string)
  default     = []
  validation {
    condition = alltrue([
      for cidr in var.private_subnet_cidrs : can(cidrhost(cidr, 0))
    ])
    error_message = "All private_subnet_cidrs must be valid CIDR blocks"
  }
}

variable "enable_nat_gateway" {
  description = "Enable NAT Gateway for private subnet outbound access"
  type        = bool
  default     = true
}

variable "enable_dns_hostnames" {
  description = "Enable DNS hostnames in VPC/VNet"
  type        = bool
  default     = true
}

variable "enable_dns_support" {
  description = "Enable DNS support in VPC/VNet"
  type        = bool
  default     = true
}

variable "tags" {
  description = "Map of tags to apply to all resources"
  type        = map(string)
  default     = {}
}

# Provider-specific resource type variables
# These allow the module to work with different cloud providers
variable "vpc_resource_type" {
  description = "Provider-specific resource type for VPC/VNet (e.g., aws_vpc, azurerm_virtual_network)"
  type        = string
  default     = ""
}

variable "subnet_resource_type" {
  description = "Provider-specific resource type for subnets (e.g., aws_subnet, azurerm_subnet)"
  type        = string
  default     = ""
}

variable "nat_gateway_resource_type" {
  description = "Provider-specific resource type for NAT Gateway (e.g., aws_nat_gateway, azurerm_nat_gateway)"
  type        = string
  default     = ""
}

variable "internet_gateway_resource_type" {
  description = "Provider-specific resource type for Internet Gateway (e.g., aws_internet_gateway, azurerm_public_ip)"
  type        = string
  default     = ""
}

variable "route_table_resource_type" {
  description = "Provider-specific resource type for route tables (e.g., aws_route_table, azurerm_route_table)"
  type        = string
  default     = ""
}

# Provider-specific configuration maps
# These will be passed to provider-specific resources
variable "vpc_provider_config" {
  description = "Provider-specific configuration map for VPC/VNet resource"
  type        = map(any)
  default     = {}
}

variable "subnet_provider_config" {
  description = "Provider-specific configuration map for subnet resources"
  type        = map(any)
  default     = {}
}

variable "nat_gateway_provider_config" {
  description = "Provider-specific configuration map for NAT Gateway resources"
  type        = map(any)
  default     = {}
}

variable "internet_gateway_provider_config" {
  description = "Provider-specific configuration map for Internet Gateway resources"
  type        = map(any)
  default     = {}
}

variable "route_table_provider_config" {
  description = "Provider-specific configuration map for route table resources"
  type        = map(any)
  default     = {}
}

