# OpenSible EKS showcase guide

This runbook prepares, executes and cleans up the Retail Store demonstration.
It separates host setup from actions performed in the OpenSible console.

## 1. Demo architecture

```text
Browser → OpenSible console → OpenSible server → custom execution worker
                                                   ├── OpenTofu → AWS EKS
                                                   ├── Conftest → policy gate
                                                   └── Ansible + Helmfile → Retail Store
```

The Docker volume stores OpenSible runtime data. The repository is mounted into
the demo worker so its playbooks, policies and application Helmfile are
available during pipeline jobs.

## 2. AWS prerequisites

Use a dedicated sandbox account where possible. The executing identity needs
permissions for EKS, EC2/VPC, IAM, ELB and the configured OpenTofu state
backend.

Verify host credentials before starting:

```bash
aws sts get-caller-identity
```

Review these files and replace the example account-specific values:

- `IaC/opentofu-eks/envs/retail-store-eks/backend.hcl`
- `IaC/opentofu-eks/envs/retail-store-eks/terraform.tfvars`
- `group_vars/all/main.yml`

The backend bucket and lock table must already exist. Never commit AWS access
keys to these files; the provider uses the standard AWS credential chain.

## 3. Local configuration

Generate a local `.env` once:

```bash
./scripts/generate-demo-env.sh
```

If `.env` already exists, the script refuses to overwrite it. To create the
file manually instead:

```bash
cp .env.example .env
openssl rand -hex 32
```

Use a different random value for every required secret. Keep
`WORKER_MAX_CONCURRENCY=1` for the showcase so infrastructure and deployment
jobs cannot compete for the same saved plan or kubeconfig.

For an existing `.env` created by an older version of this PoC, add these host
paths explicitly (use your own absolute home directory):

```dotenv
AWS_CONFIG_DIR=/home/your-user/.aws
KUBECONFIG_DIR=/home/your-user/.kube
```

Without them, Compose falls back to repository-local `.aws` and `.kube`
directories. That is safe for configuration validation but does not provide
your existing AWS login or kubeconfig to the worker.

## 4. Vault configuration

The application database password is referenced as
`retail_store_database_password` from `group_vars/all/vault.yml`.

Create or edit it using Ansible Vault:

```bash
ansible-vault edit group_vars/all/vault.yml
```

Expected encrypted variable:

```yaml
retail_store_database_password: use-a-strong-demo-password
```

In OpenSible, attach the matching vault password to the project under
**Infrastructure → Vaults**. Do not put the vault password in Git or `.env`.

## 5. Start OpenSible

```bash
./scripts/demo-preflight.sh
docker compose up -d --build
docker compose ps
docker compose logs -f opensible-server opensible-worker
```

Open <http://localhost:8089>. On the first run, use the administrator password
from the server startup log if `ADMIN_INITIAL_PASSWORD` is empty.

Expected healthy state:

- Console is reachable.
- Server API responds.
- The `retail-store-eks-worker` appears online.
- Worker tags include `aws`, `eks`, `kubernetes` and `helmfile`.

## 6. Create the OpenSible project

Create a project backed by this repository:

```text
https://github.com/Honeyshah624/retail-store-opensible
```

Synchronize it and verify that OpenSible detects:

- `inventory.yml`
- the four Retail Store playbooks
- `group_vars/all/`
- the EKS stack template and environment

## 7. Show ready-made templates

Open **Infrastructure → Blueprints** and select
**Retail Store on Amazon EKS**.

The form demonstrates how OpenSible turns reusable automation into a governed,
self-service job. Configure:

| Field | Demo value |
|---|---|
| AWS region | `ap-south-1` or the region in `terraform.tfvars` |
| EKS cluster | `retail-store-dev-eks` |
| Namespace | `default` |
| Application directory | `/workspace/opensible/retail-store-sample-app/src/app` |

Choose **Save job** to show the generated Ansible YAML and Git-managed reuse.
Run it only after the EKS cluster exists.

The generic templates in the catalog can also demonstrate reusable Docker,
Kubernetes, database, security and CI/CD automation. Only cards marked
available should be presented as executable.

## 8. Import demo pipelines

Create an API token in OpenSible and copy the current project ID. Importing is
idempotent by pipeline name:

```bash
export OPENSIBLE_API_TOKEN='your-api-token'
export OPENSIBLE_PROJECT_ID='your-project-id'
./scripts/import-demo-pipelines.sh
unset OPENSIBLE_API_TOKEN OPENSIBLE_PROJECT_ID
```

The script imports:

- `Retail Store EKS End-to-End`
- `Retail Store EKS Destroy`

You may instead create these definitions using the OpenSible API manually.

## 9. Provision and deploy

Open **CI/CD → Pipelines**, run **Retail Store EKS End-to-End**, and narrate:

1. OpenTofu initializes and validates the reusable EKS stack.
2. OpenTofu creates a saved plan.
3. Rego policies inspect its JSON representation.
4. The run pauses at the approval gate.
5. The reviewer checks the plan and policy logs and approves it.
6. OpenSible applies that saved plan.
7. Ansible creates kubeconfig and verifies the EKS nodes.
8. Helmfile deploys the Retail Store application.
9. Kubernetes readiness checks complete.
10. The run reports the public LoadBalancer address.

Do not approve if policy checks fail or the plan contains unexpected resource
deletions or a different region/account.

## 10. Suggested showcase sequence

| Time | Screen | Message |
|---:|---|---|
| 1 min | Dashboard/project | One control plane for infrastructure and deployment |
| 2 min | Stack Blueprint | Reusable self-service automation with guided inputs |
| 2 min | EKS stack | Infrastructure configuration is repeatable and versioned |
| 2 min | Pipeline run | OpenTofu, policy, approval and Ansible are connected |
| 2 min | Approval/logs | Human governance without losing automation |
| 2 min | Kubernetes/app | Same workflow delivers a working business application |
| 1 min | Destroy pipeline | Controlled cleanup reduces risk and cost |

## 11. Cleanup

Run **Retail Store EKS Destroy** and review the separate destruction approval.
The workflow removes Kubernetes workloads and AWS-created dependencies before
OpenTofu destroys the EKS stack.

Verify cleanup in AWS:

```bash
aws eks describe-cluster \
  --region ap-south-1 \
  --name retail-store-dev-eks
```

The expected result after successful cleanup is `ResourceNotFoundException`.
Also check EC2 Load Balancers, NAT/VPC resources and CloudFormation resources
if additional controllers were installed during the demo.

## 12. Troubleshooting

| Symptom | Check |
|---|---|
| Worker offline | Registration secret, server URL and worker logs |
| AWS authorization error | `aws sts get-caller-identity` inside the worker |
| OpenTofu init failure | S3 bucket, backend region and DynamoDB table |
| Policy stage cannot find plan | Plan stage completion and shared workspace mount |
| Vault decryption failure | Project vault attachment and vault password |
| kubeconfig failure | Cluster name, AWS region and executing IAM identity |
| Helmfile failure | Worker tool versions and application directory |
| LoadBalancer timeout | Service events, subnets, security groups and AWS quota |

Useful commands:

```bash
docker compose logs --tail=200 opensible-server
docker compose logs --tail=200 opensible-worker
docker compose exec opensible-worker aws sts get-caller-identity
docker compose exec opensible-worker kubectl version --client
docker compose exec opensible-worker helmfile --version
```
