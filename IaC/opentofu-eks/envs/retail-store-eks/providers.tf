# Retail Store EKS AWS provider.
# Credentials come from the standard AWS credential chain
# (prefer an IAM role in production); no access keys are stored in IaC code.
provider "aws" {
  region = var.region
}
