package main

import rego.v1

required_tags := {"managed_by", "env", "project"}

tagged_resource_types := {
  "aws_vpc",
  "aws_subnet",
  "aws_internet_gateway",
  "aws_route_table",
  "aws_iam_role",
  "aws_eks_cluster",
  "aws_eks_node_group",
}

allowed_node_instance_types := {
  "t3.medium",
  "t3.large",
  "m7i-flex.large",
}

deny contains message if {
  resource := input.resource_changes[_]
  resource.mode == "managed"
  resource.change.actions != ["delete"]
  tagged_resource_types[resource.type]
  tags := object.get(resource.change.after, "tags", {})
  some tag in required_tags
  object.get(tags, tag, "") == ""
  message := sprintf("%s: required tag %q is missing", [resource.address, tag])
}

deny contains message if {
  resource := input.resource_changes[_]
  resource.type == "aws_eks_node_group"
  resource.change.actions != ["delete"]
  some instance_type in resource.change.after.instance_types
  not allowed_node_instance_types[instance_type]
  message := sprintf("%s: node instance type %q is not approved", [resource.address, instance_type])
}

deny contains message if {
  resource := input.resource_changes[_]
  resource.type == "aws_eks_node_group"
  resource.change.actions != ["delete"]
  resource.change.after.disk_size < 20
  message := sprintf("%s: node disk size must be at least 20 GiB", [resource.address])
}

deny contains message if {
  resource := input.resource_changes[_]
  resource.type == "aws_eks_node_group"
  resource.change.actions != ["delete"]
  resource.change.after.scaling_config[0].max_size > 10
  message := sprintf("%s: node group maximum size must not exceed 10", [resource.address])
}

