variable "aws_access_key" {
  type        = string
  sensitive   = true
  description = "AWS access key ID."
}

variable "aws_secret_key" {
  type        = string
  sensitive   = true
  description = "AWS secret access key."
}

variable "env" {
  type        = string
  description = "Short environment tag (dev / sit / prod)."
}

variable "project_name" {
  type        = string
  description = "Naming prefix for all resources: <project_name>-<env>-<role>."
}

variable "region" {
  type        = string
  description = "AWS region."
}

variable "kubernetes_version" {
  type        = string
  description = "EKS Kubernetes control plane version supported in the selected AWS region."
}

# ---------- Networking ----------
variable "vpc_cidr" {
  type        = string
  description = "CIDR block for the EKS VPC."
}

variable "public_subnet_cidrs" {
  type        = list(string)
  description = "Public subnet CIDRs — one per AZ. Must contain at least 2 for EKS."
}

variable "availability_zones" {
  type        = list(string)
  default     = []
  description = "AZ names (e.g. [\"us-east-1a\",\"us-east-1b\"]). Leave empty to auto-pick the first N AZs in the region."
}

variable "endpoint_public_access" {
  type        = bool
  description = "Expose the EKS control plane API endpoint publicly."
}

variable "endpoint_private_access" {
  type        = bool
  description = "Expose the EKS control plane API endpoint inside the VPC."
}

variable "public_access_cidrs" {
  type        = list(string)
  description = "CIDRs allowed to reach the public EKS API endpoint."
}

# ---------- IAM roles ----------
variable "create_iam_roles" {
  type        = bool
  description = "When true, OpenSible creates the EKS cluster and node IAM roles. When false, provide existing role ARNs."
}

variable "existing_cluster_role_arn" {
  type        = string
  default     = ""
  description = "Existing IAM role ARN for the EKS control plane. Required when create_iam_roles is false."
}

variable "existing_node_role_arn" {
  type        = string
  default     = ""
  description = "Existing IAM role ARN for EKS managed node groups. Required when create_iam_roles is false."
}

# ---------- Primary node group ----------
variable "primary_instance_type" {
  type        = string
  description = "EC2 instance type for the primary managed node group."
}

variable "primary_disk_size_gb" {
  type        = number
  description = "Root volume size in GiB for primary worker nodes."
}

variable "primary_capacity_type" {
  type        = string
  description = "ON_DEMAND or SPOT."
  validation {
    condition     = contains(["ON_DEMAND", "SPOT"], var.primary_capacity_type)
    error_message = "primary_capacity_type must be 'ON_DEMAND' or 'SPOT'."
  }
}

variable "primary_ami_type" {
  type        = string
  description = "EKS optimized AMI type for primary worker nodes."
}

variable "primary_enable_autoscaling" {
  type        = bool
  description = "Whether the primary node group uses the configured min and max sizes."
}

variable "primary_desired_size" {
  type        = number
  description = "Fixed desired node count when autoscaling is disabled."
}

variable "primary_min_size" {
  type        = number
  description = "Minimum primary node count when autoscaling is enabled."
}

variable "primary_max_size" {
  type        = number
  description = "Maximum primary node count when autoscaling is enabled."
}

# ---------- Extra node groups ----------
variable "extra_node_groups" {
  type = map(object({
    instance_type      = optional(string)
    disk_size_gb       = optional(number)
    capacity_type      = optional(string)
    ami_type           = optional(string)
    desired_size       = optional(number)
    enable_autoscaling = optional(bool)
    min_size           = optional(number)
    max_size           = optional(number)
    labels             = optional(map(string))
  }))
  default = {}
}

variable "labels" {
  type    = map(string)
  default = {}
}
