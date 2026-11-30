# Retail Store infrastructure policies

These Rego policies are evaluated by Conftest against the JSON representation
of the exact OpenTofu `tfplan` that the pipeline will apply.

The policy gate requires:

- EKS private endpoint access to be enabled.
- EKS public endpoint access, when enabled, to exclude `0.0.0.0/0`.
- Security groups not to expose SSH to `0.0.0.0/0`.
- Project-managed AWS resources to carry `managed_by`, `env`, and `project` tags.
- EKS nodes to use approved `t3.medium` or `t3.large` instance types.
- EKS node disks to be at least 20 GiB.
- EKS node groups to have a maximum size of 10 or less.

Any `deny` result makes the Policy as Code pipeline stage fail before manual
approval and before AWS infrastructure is changed.

