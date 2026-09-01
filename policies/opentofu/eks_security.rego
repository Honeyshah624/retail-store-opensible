package main

import rego.v1

deny contains message if {
  resource := input.resource_changes[_]
  resource.type == "aws_eks_cluster"
  resource.change.actions != ["delete"]
  config := resource.change.after.vpc_config[0]
  config.endpoint_private_access != true
  message := sprintf("%s: EKS private API endpoint access must be enabled", [resource.address])
}

deny contains message if {
  resource := input.resource_changes[_]
  resource.type == "aws_eks_cluster"
  resource.change.actions != ["delete"]
  config := resource.change.after.vpc_config[0]
  config.endpoint_public_access == true
  some cidr in config.public_access_cidrs
  cidr == "0.0.0.0/0"
  message := sprintf("%s: EKS public API access must not allow 0.0.0.0/0", [resource.address])
}

deny contains message if {
  resource := input.resource_changes[_]
  resource.type == "aws_security_group"
  resource.change.actions != ["delete"]
  some rule in object.get(resource.change.after, "ingress", [])
  object.get(rule, "from_port", 65535) <= 22
  object.get(rule, "to_port", -1) >= 22
  some cidr in object.get(rule, "cidr_blocks", [])
  cidr == "0.0.0.0/0"
  message := sprintf("%s: SSH port 22 must not be exposed to 0.0.0.0/0", [resource.address])
}

