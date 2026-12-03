# OpenSible UI, workflow, storage and FAQ guide

This document explains the upgraded OpenSible Retail Store PoC from the first
screen to the last sidebar section. It is intended for developers, platform
engineers, technical leads, security reviewers, project stakeholders and
business decision-makers.

The descriptions below refer to this repository and its current OpenSible
base. Where behavior is specific to this PoC, it is identified explicitly.

## 1. What OpenSible does

OpenSible is a self-hosted automation control plane. It connects tools that
would otherwise be operated separately:

- OpenTofu provisions infrastructure.
- Ansible configures systems and performs deployment tasks.
- Git stores version-controlled OpenTofu, inventories, playbooks and roles.
- Workers execute jobs outside the web server.
- Pipelines connect plan, policy, approval, apply and deployment stages.
- Secrets and vaults supply credentials without putting plaintext values in
  normal source files.
- The UI provides one place to launch, approve, monitor and audit operations.

OpenSible does not remove the need for good OpenTofu modules or Ansible
automation. It governs, executes and connects them.

```text
User / API
    ↓
OpenSible console
    ↓
OpenSible server ─── persistent project data and encrypted secrets
    ↓
Execution worker
    ├── OpenTofu → AWS/EKS infrastructure
    ├── Conftest → Rego policy checks
    └── Ansible → kubectl/Helmfile → Retail Store application
```

## 2. Important concepts

| Concept | Meaning | Typical source of truth |
|---|---|---|
| Project | Isolation boundary for Git source, stacks, inventories, jobs and pipelines | OpenSible data volume plus linked Git repository |
| Stack | One OpenTofu working environment | Project stack directory and preferably remote state |
| Playbook | Ansible instructions describing configuration or deployment | Git repository |
| Role | Reusable Ansible task structure | Git repository |
| Template | Server-side generator that creates a configured job/playbook | `server/templates/` |
| Blueprint | Catalog card and guided form connected to a template | `IaC/blueprints/` or Community Hub |
| Pipeline | Ordered automation stages such as plan, policy, approval and apply | Project data volume |
| Run | One execution of a stack, playbook or pipeline | Project execution history in the data volume |
| Worker | Agent that claims and executes queued work | Separate worker container or host |
| Project secret | Credential used inside one project | Project secrets directory in the data volume |
| Global secret | Reusable platform-level Git, registry or vault credential | AES-GCM-encrypted file in the data volume |
| Ansible Vault | Encryption for YAML variables committed to Git | Encrypted file in the repository; password stored separately |

## 3. UI walkthrough: Overview

### 3.1 Home / Dashboard

Purpose:

- Shows the active project.
- Shows the number of projects, OpenTofu stacks and Ansible playbooks.
- Shows active infrastructure runs and recent stacks.
- Allows a new project to be created.

What to demonstrate:

1. Create or select a project.
2. Show that every cloud, infrastructure and pipeline operation is performed
   in the active project context.
3. Use Recent Stacks and Active Runs as the operational starting point.

Important point: always confirm the active project before running or approving
an operation.

## 4. UI walkthrough: Cloud

### 4.1 Summary

Purpose:

- Shows OpenTofu execution history.
- Shows queued, running, successful and failed operations.
- Allows run details and logs to be inspected or downloaded.

Use this page to answer: “What infrastructure operation ran, when did it run,
who triggered it and what was the result?”

### 4.2 Stacks

Purpose:

- Lists the current project's OpenTofu stacks.
- Shows provider and latest status.
- Opens stack details for plan, apply, refresh and destroy operations.

A stack is not merely an AWS resource. It is the OpenTofu workspace and
configuration OpenSible uses to manage a related set of resources.

### 4.3 New Stack

Purpose:

- Creates infrastructure using provider-specific forms.
- Supports providers exposed by the current OpenSible build, including AWS,
  EKS, Kubernetes, GCP/GKE, Hetzner, Cloudflare and ByteDC.
- Can import an existing stack where supported.

For this PoC, the relevant path is Amazon EKS. The reusable EKS environment is
under `IaC/opentofu-eks/envs/retail-store-eks/`.

Recommended sequence:

1. Configure the stack.
2. Run validation.
3. Run Plan.
4. Review the resource diff and policy result.
5. Approve only the expected change.
6. Apply the saved plan.

### 4.4 Cost Analysis

Purpose:

- Summarizes estimated infrastructure costs by provider and resource category.
- Helps compare compute, storage, network and managed service impact.

Cost values are estimates, not invoices. Actual billing remains authoritative
in the cloud provider.

### 4.5 Cloud Project Settings

Purpose:

- Controls project-specific cloud behavior and provider configuration.
- Connects reusable credentials or secrets where supported.

Do not place AWS access keys directly in `.tf`, `.tfvars`, pipeline JSON or
playbooks. Use the worker's AWS credential chain or a managed secret.

## 5. UI walkthrough: Infrastructure

### 5.1 Deployment

Purpose:

- Launches Ansible playbooks, roles or generated templates.
- Selects inventory files, groups and hosts.
- Selects remote user, privilege escalation, strategy and Ansible Vault.
- Supports check mode, extra variables, verbosity, forks and timeouts.
- Shows live logs and previous execution history.

The Deployment page is useful for controlled operational jobs that do not need
a complete multi-stage pipeline.

### 5.2 Jobs / Templates

Purpose:

- Shows ready-made server templates.
- Collects values through a form.
- Renders an Ansible job or playbook.
- Saves a reusable job instance or executes it.

Templates are generators, not opaque binaries. The generated YAML can be
reviewed and version-controlled.

This PoC adds the `Retail Store on Amazon EKS` template in
`server/templates/retail_store_eks.py`.

### 5.3 Stack Hub / Blueprints

Purpose:

- Shows reusable automation as a searchable catalog.
- Supports bundled Local blueprints and the OpenSible Community Hub.
- Opens a guided form when a blueprint is wired to an executable template.
- Can create a saved job or run a one-time sandbox job.

A blueprint with `available: true`, a valid `templateId` and a form schema is
executable. Other cards may be informational previews until their execution
template is implemented.

This PoC's EKS blueprint is stored in:

```text
IaC/blueprints/kubernetes/retail-store-eks/
```

### 5.4 Hosts

Purpose:

- Manages inventory groups and hosts.
- Adds or imports hosts.
- Checks SSH connectivity.
- Sets host/group variables and connection secrets.
- Exports inventory information.
- Warns when a sensitive-looking variable is not vault-encrypted.

Hosts should be treated as inventory, not as an alternative secret store.

### 5.5 Playbooks & Roles

Purpose:

- Discovers playbooks and roles from the active project's repository.
- Allows reusable Ansible content to be reviewed and executed.
- Keeps operational automation close to Git.

For this PoC, important playbooks include:

- `playbooks/retail-store-deploy.yml`
- `playbooks/retail-store-destroy.yml`
- `playbooks/retail-store-policy-check.yml`
- `playbooks/retail-store-eks-dependency-cleanup.yml`

### 5.6 Vaults & Secrets

This page has three related areas:

1. Vault Keys stores the password needed to decrypt an Ansible Vault.
2. Vault Files shows encrypted repository files such as
   `group_vars/all/vault.yml`.
3. Project Secrets stores project-specific SSH keys and login credentials.

The UI normally displays secret metadata or “value present”, not the original
secret value. Editing a credential normally replaces its secret material.

### 5.7 Infrastructure Project Settings

Purpose:

- Edits the active project.
- Configures its Git source and repository layout.
- Pulls from or pushes project content to Git.

This page is central to GitOps. OpenSible's runtime data and Git are different:
Git is the desired, reviewable source for automation code; the data volume
holds OpenSible records, credentials, queues and execution history.

## 6. UI walkthrough: CI/CD

### 6.1 Pipelines

Purpose:

- Lists project pipelines.
- Shows their stages and trigger configuration.
- Starts an end-to-end run.

This PoC includes two ready-to-import definitions:

- `retail-store-pipeline.json`: plan → policy → approval → apply → deploy and
  validate.
- `retail-store-destroy-pipeline.json`: approval and controlled cleanup.

Import them with:

```bash
export OPENSIBLE_API_TOKEN='your-api-token'
export OPENSIBLE_PROJECT_ID='your-project-id'
./scripts/import-demo-pipelines.sh
unset OPENSIBLE_API_TOKEN OPENSIBLE_PROJECT_ID
```

### 6.2 Run History

Purpose:

- Shows current and previous pipeline runs.
- Shows each stage and its status.
- Displays stage logs.
- Provides Approve and Reject actions when a run reaches an approval gate.

The approval is a governance control. It does not replace technical review:
the reviewer should inspect the OpenTofu plan, policy result, AWS account,
region and destructive changes before approving.

## 7. UI walkthrough: System

### 7.1 Settings

Purpose:

- Controls server and automation settings.
- Configures logging, history retention, upload limits and backups.
- Shows or manages the global secret encryption-key status.

Replacing the encryption key makes secrets encrypted with the old key
undecryptable. Back up the key securely and rotate credentials through a
planned procedure.

### 7.2 Users Management

Purpose:

- Creates, edits and disables users.
- Resets passwords.
- Creates roles and assigns permissions.

Use least privilege. Separate infrastructure authors, operators, approvers,
auditors and platform administrators where the organization requires it.

### 7.3 Workers

Purpose:

- Registers execution workers.
- Shows online/offline state, labels/tags and capacity.
- Rotates worker tokens.
- Enables, disables or deletes workers.

This PoC worker advertises AWS, EKS, Kubernetes and Helmfile capabilities. Its
image also contains OpenTofu, Ansible, AWS CLI, kubectl, Helm, Helmfile, Helm
Diff and Conftest.

### 7.4 Secrets Management

Purpose:

- Manages global Git, registry, basic-auth and vault credentials.
- Makes selected credentials reusable across projects.
- Applies permission checks before secret operations.

Secret material is encrypted at rest using AES-GCM with a random salt and
nonce. Normal list/get API responses remove the actual private key, token or
password.

### 7.5 API

Purpose:

- Shows the API base URL and authentication method.
- Opens Swagger/OpenAPI documentation.
- Creates, rotates, revokes and deletes API tokens.

API tokens are appropriate for scripts and integrations. Give each integration
its own token so it can be revoked without affecting human users or unrelated
systems.

## 8. Where workflows and related data are stored

With this repository's Docker Compose configuration, `/app/data` is backed by
the `opensible-data` named Docker volume.

| Item | Container location | Recommended way to access it |
|---|---|---|
| Pipeline definitions | `/app/data/projects/<project-id>/cicd/pipelines/*.json` | CI/CD → Pipelines or API |
| Pipeline run records | `/app/data/projects/<project-id>/cicd/runs/*.json` | CI/CD → Run History or API |
| Pipeline artifacts | `/app/data/projects/<project-id>/cicd/artifacts/<run-id>/` | Run/API artifact endpoint |
| Pipeline step logs | `/app/data/projects/<project-id>/cicd/runs/<run-id>/step_<index>.log` | Run History → stage log |
| OpenTofu execution history | `/app/data/projects/<project-id>/history/` | Cloud → Summary |
| Project repository checkout | `/app/data/projects/<project-id>/repo/` | Project Git sync and relevant UI pages |
| Generated playbooks | `/app/data/projects/<project-id>/runtime/generated_playbooks/` | Jobs/Templates and execution details |
| Project secrets | `/app/data/projects/<project-id>/secrets/` | Infrastructure → Vaults & Secrets |
| Global secrets | `/app/data/global/secrets/*.json` | System → Secrets Management |
| Global encryption key fallback | `/app/data/global/secrets/.encryption_key` | System Settings; do not expose contents |
| Retail Store source pipeline examples | Repository root JSON files | Import script; review through Git |
| Templates | `server/templates/` in this repository/image | Jobs/Templates UI |
| Blueprints | `IaC/blueprints/` in this repository/image | Infrastructure → Blueprints |
| OpenTofu code | `IaC/` and project stack workspace | Cloud → Stacks and Git |
| Ansible playbooks and roles | Git project repository | Playbooks & Roles / Deployment |

### 8.1 What each UI area writes in the backend

The UI does not store data in the browser as the system of record. It calls
the server API, and the server writes into `DATA_DIR` (`/app/data` in Docker)
or into the active project's Git-backed workspace.

| UI area or action | Backend persistence | Protection / important note |
|---|---|---|
| Create or edit a project | `/app/data/config.db` and `/app/data/projects/<project-id>/project.json` | Project metadata; repository content is kept separately |
| Configure or synchronize Git | `/app/data/projects/<project-id>/repo/`, `project.json` and `.sync_state.json` | Git credentials should be referenced from managed secrets, not embedded in the URL |
| Create or edit a cloud stack | `/app/data/projects/<project-id>/stacks/envs/<stack>/` | Contains OpenTofu configuration, generated variables and backend configuration |
| Enter a cloud provider credential in a stack form | `/app/data/projects/<project-id>/.cloud-provisioning/<stack>/secrets.json` | Values are AES-GCM encrypted using `GLOBAL_SECRETS_ENCRYPTION_KEY` |
| Run OpenTofu | Project `history/`, `.cloud-provisioning/` metadata and the configured OpenTofu state backend | Production state should use an encrypted remote backend with locking |
| Edit inventory, group variables or host variables | `/app/data/projects/<project-id>/repo/inventories/`, `group_vars/` or `host_vars/` | Git-synced content; plaintext values can be committed, so do not put secrets here |
| Create a playbook in the UI | UI metadata under `ui/playbooks/` and YAML under `repo/playbooks/` | Generated execution copies can also appear under `runtime/generated_playbooks/` |
| Run a playbook or template job | `/app/data/projects/<project-id>/history/executions/` and `history/logs/` | Logs can accidentally contain values printed by tools; use Ansible `no_log` for secret-bearing tasks |
| Create a pipeline | `/app/data/projects/<project-id>/cicd/pipelines/*.json` | Pipeline definitions are project-scoped but are not automatically committed to Git |
| Run or approve a pipeline | `/app/data/projects/<project-id>/cicd/runs/` and `cicd/artifacts/` | Approval and run status are available through Run History |
| Create a project SSH/login secret | `/app/data/projects/<project-id>/secrets/ssh_keys/` or `secrets/git_auth/` | API masks material and files use mode `0600`; current implementation does not apply the global AES layer to these files |
| Create an Ansible Vault key | `/app/data/projects/<project-id>/secrets/vault_keys/<key-id>.pass` plus metadata JSON | Password file uses mode `0600`; protect the data volume and backups |
| Save an Ansible Vault file | Encrypted `$ANSIBLE_VAULT` content under the project `repo/` | Ciphertext may be committed to Git; the vault password must not be committed |
| Create a global secret | `/app/data/global/secrets/<secret-id>.json` | Private key, passphrase, token and password fields are AES-GCM encrypted |
| Create or edit users and roles | `/app/data/auth/auth.db` | Passwords are hashed; RBAC and audit records use SQLite |
| Register a worker | `/app/data/workers/<worker-id>.json` and execution index data | Worker tokens must be protected and rotated when exposed |
| Create an API token | `/app/data/api_tokens/index.json` | Only a salted hash is stored; the plaintext token is shown once |
| Change system settings | `/app/data/config.db` | Settings are stored as JSON values in SQLite |
| Use Cost Analysis | `/app/data/cost/` | Pricing catalogs, estimates and reports are JSON records |
| Create a backup | `/app/data/backups/` | Backups are sensitive because they can include credentials and operational history |

### 8.2 How to inspect storage without exposing secrets

Use the UI or API for normal operation. For troubleshooting, administrators
with Docker access can inspect the structure without printing file contents:

```bash
# Find the Compose volume name and host mount point.
docker volume ls | grep opensible-data
docker volume inspect opensible_opensible-data

# List backend files from inside the server container. This prints paths only.
docker compose exec opensible-server \
  sh -lc 'find /app/data -maxdepth 6 -type f | sort'

# List one project's workflow and secret filenames without displaying values.
docker compose exec opensible-server \
  sh -lc 'find /app/data/projects/<project-id>/cicd -maxdepth 4 -type f | sort'
docker compose exec opensible-server \
  sh -lc 'find /app/data/projects/<project-id>/secrets -maxdepth 4 -type f | sort'
```

Do not use `cat`, `jq`, `docker cp`, backup downloads or database queries on a
secret file during a shared demo. The fact that an API masks a value does not
make direct filesystem access safe. Direct edits are also unsupported because
they bypass validation, authorization and audit behavior.

To identify the host path used by Docker for the data volume:

```bash
docker volume ls | grep opensible-data
docker volume inspect opensible_opensible-data
```

The exact volume prefix can differ if Compose uses a different project name.
Prefer the UI and API over editing runtime JSON directly. Manual file edits can
bypass validation, permissions and audit behavior.

## 9. Where secrets are stored and how they can be viewed

### Global secrets

- Stored under `/app/data/global/secrets/`.
- Private keys, tokens and passwords are AES-GCM encrypted.
- The UI shows name, type and safe metadata rather than plaintext material.
- Authorized users can edit/replace or delete a secret.
- The same `GLOBAL_SECRETS_ENCRYPTION_KEY` must remain available after restart
  or restore.

### Project secrets

- Stored under `/app/data/projects/<project-id>/secrets/`.
- Used for SSH, login/password and project-specific operations.
- API responses sanitize actual secret fields.
- Protect the Docker volume and its backups because project secret files and
  vault password files depend on host filesystem protection and permissions.

### Ansible Vault files

- The YAML file can safely be stored in Git when it begins with an
  `$ANSIBLE_VAULT` encrypted header.
- The vault password is stored separately in the project's protected data
  directory.
- An authorized user with the configured vault key can view or edit decrypted
  content through Vaults & Secrets.
- Git users without the vault password see only ciphertext.

### Environment secrets

- Compose bootstrap secrets are stored in the local `.env` file.
- `.env` is ignored by Git and should have restrictive permissions.
- Production deployments should use a dedicated secret manager or Docker/
  Kubernetes secret injection rather than distributing `.env` files.

Never print secrets with `docker compose config`, commit them to Git, paste
them into tickets, or store them in pipeline stage commands.

### 9.1 Can OpenSible store secrets in AWS Secrets Manager or Azure Key Vault?

Not as a native UI storage backend in the current repository. The current
code has no setting that changes **Secrets Management** from local
`/app/data` files to AWS Secrets Manager or Azure Key Vault. A `vault_token`
global-secret type is credential metadata for a Vault-compatible integration;
it does not automatically make HashiCorp Vault, OpenBao, AWS or Azure the
storage backend. The OpenBao template provisions OpenBao but also does not
automatically connect it to OpenSible secret CRUD.

External secret services can still be used in three practical ways:

| Integration pattern | What it accomplishes | Current status / work required |
|---|---|---|
| Inject server bootstrap secrets | Fetch `GLOBAL_SECRETS_ENCRYPTION_KEY`, JWT and registration secrets from AWS/Azure before starting Compose, or inject them through Kubernetes/Docker secrets | Works operationally, but the deployment wrapper or orchestrator must perform the fetch |
| Fetch application secrets inside a playbook | The worker uses its AWS IAM role or Azure managed identity to read a value only when a job runs | Requires the appropriate CLI/Ansible collection and a `no_log: true` task; do not persist the returned value in logs or facts |
| Use External Secrets Operator in EKS | Synchronizes AWS Secrets Manager or Azure Key Vault values into Kubernetes Secrets for the Retail Store application | Kubernetes integration, not OpenSible UI secret storage; requires ESO and cloud identity configuration |
| Implement an OpenSible secret-provider adapter | Makes UI create/read/update/delete operations use AWS or Azure directly | Not implemented; requires backend code, RBAC/audit handling, worker secret references and tests |

For this AWS EKS PoC, the recommended production direction is:

1. Give the worker an IAM role instead of long-lived AWS access keys.
2. Keep `GLOBAL_SECRETS_ENCRYPTION_KEY` in AWS Secrets Manager and inject it
   into the server at startup.
3. Put application credentials in AWS Secrets Manager.
4. Let the deployment playbook or External Secrets Operator retrieve them at
   runtime.
5. Keep only secret names/ARNs in Git and pipeline definitions.
6. Mark every Ansible task that handles returned secret material with
   `no_log: true`.

The current custom worker includes AWS CLI, so AWS runtime retrieval can be
added without adding another CLI. It does not currently install the
`amazon.aws` or Azure Ansible collections, and it does not include Azure CLI.
Azure Key Vault support therefore requires extending `custom-worker/Dockerfile`
or using a purpose-built Azure worker image.

### 9.2 Can an administrator view an existing secret value?

- Global secret list/get APIs return safe metadata, not the private key,
  password or complete token.
- Project secret APIs return whether material is present and its length, not
  the material itself.
- API-token plaintext is shown only when created or rotated; the stored value
  is a salted hash and cannot be recovered.
- Ansible Vault content can be decrypted in the authorized Vaults & Secrets
  workflow because OpenSible has the selected vault key. Avoid doing this on a
  shared screen.
- A host administrator with access to the Docker volume and encryption key has
  a highly privileged trust position. Restrict that access and audit it.

## 10. Ready-made workflows versus manual workflows

The short answer is: both are supported.

### Ready to use in this PoC

- Retail Store EKS end-to-end pipeline JSON.
- Retail Store EKS destroy pipeline JSON.
- Retail Store on Amazon EKS guided blueprint.
- Retail Store EKS server template.
- EKS OpenTofu environment.
- Deployment, validation, policy and cleanup playbooks.
- General OpenSible templates for common infrastructure jobs.
- Local and Community Hub blueprint catalogs.

### What still needs to be created or customized

- Organization-specific AWS networking, IAM, state backend and naming.
- Application-specific deployment logic not covered by a template.
- Custom approval rules and role assignments.
- Git webhook/trigger configuration.
- Policies that reflect the organization's security and cost standards.
- Production backup, monitoring, HA and disaster-recovery design.

Templates and blueprints accelerate creation, but a team must still review the
generated automation and own its production behavior.

## 11. How OpenSible knows which OpenTofu and Ansible code to run

OpenSible does not automatically convert OpenTofu into an Ansible playbook.
They solve different parts of the workflow:

```text
OpenTofu: create VPC, IAM, EKS and node groups
    ↓ outputs / known cluster name and region
Ansible: create kubeconfig and run deployment tasks
    ↓
Helmfile: deploy Retail Store charts
    ↓
kubectl: verify nodes, pods, services and LoadBalancer
```

OpenSible connects them using explicit project and pipeline configuration:

1. The selected project identifies the Git checkout and data directory.
2. A stack stage names the OpenTofu stack and action.
3. A playbook stage names the Ansible playbook, inventory and variables.
4. The server creates an execution payload.
5. A compatible worker claims the execution.
6. The worker runs the requested tool and sends status/logs back to OpenSible.
7. A pipeline advances only when the current stage succeeds or is approved.

Therefore, file names, stack names, inventory paths, worker tags and variables
must be kept consistent.

## 12. Retail Store showcase flow

1. Select the Retail Store project.
2. Open Infrastructure → Blueprints.
3. Open Retail Store on Amazon EKS and review its guided inputs.
4. Open CI/CD → Pipelines.
5. Run Retail Store EKS End-to-End.
6. Inspect the OpenTofu plan.
7. Inspect the Rego/Conftest policy result.
8. Approve the run only when both are acceptable.
9. Watch OpenTofu apply create EKS.
10. Watch Ansible create kubeconfig and invoke Helmfile.
11. Review Kubernetes readiness and LoadBalancer output.
12. Demonstrate the application.
13. Run the separate destruction pipeline when finished.

## 13. Frequently asked questions: engineers and technical leads

### Does OpenSible replace OpenTofu or Ansible?

No. It uses them as execution engines and adds a UI, projects, workers,
pipelines, approvals, secrets, history, RBAC and GitOps coordination.

### Does OpenSible replace Jenkins, GitHub Actions or GitLab CI?

It can replace or simplify infrastructure-focused pipelines that mainly run
OpenTofu, Ansible and approval steps. General application build, unit test,
artifact publishing and complex software-delivery workflows may remain in an
existing CI system. The two systems can integrate through API or webhook
triggers.

### Do we have to write playbooks ourselves?

For custom business applications, usually yes. OpenSible provides templates
and blueprints that generate reusable playbooks for supported use cases. Teams
still own custom application logic, validation and rollback behavior.

### Can OpenSible generate playbooks from OpenTofu?

Not automatically. A pipeline can pass known values or outputs between stages,
but OpenTofu modules and Ansible playbooks remain separate, explicit code.

### Where is OpenTofu state stored?

That depends on the stack backend configuration. This EKS PoC uses an S3
backend with locking configuration. Production state should be remote,
encrypted, access-controlled and backed up. The OpenSible data volume should
not be treated as the only state backup.

### Are plans applied exactly as reviewed?

The PoC pipeline creates a saved plan and applies that plan after policy and
approval. The engine also cleans up saved plan files after final completion or
rejection. Review account, region and destructive changes before approval.

### How are concurrent operations controlled?

The showcase sets worker concurrency to one to avoid competing EKS plan/apply
or kubeconfig operations. Larger installations should design worker pools,
tags, queueing and state locking deliberately.

### Is there drift detection?

OpenTofu plan/refresh operations reveal differences between desired code and
real infrastructure. Whether these checks run automatically depends on the
configured schedules and pipelines.

### Does the UI hide all sensitive information from logs?

Secret APIs sanitize stored values, but commands and third-party tools can
still print sensitive data if playbooks or scripts are written poorly. Use
`no_log` in Ansible where appropriate, avoid shell tracing and review logs.

### Can workers be separated by environment?

Yes. Use different workers/tags for development, staging, production, cloud,
network zone or capability. Pipelines should target the intended worker
capability rather than allowing every worker to access every credential.

### Is the current storage highly available?

This repository uses file-based project storage in a Docker named volume. It
is appropriate for a PoC and small self-hosted deployment, but a production HA
design needs tested backup/restore, shared-storage strategy, monitoring and
failure procedures.

### Can we edit pipeline JSON directly on disk?

Technically the records are JSON, but direct editing is not recommended. Use
the UI, API or import script so validation, project isolation and history are
preserved.

### What happens if the global encryption key is lost or changed?

Existing global secrets cannot be decrypted. Back up the key separately and
securely. Key rotation requires controlled secret recreation/re-encryption.

### What is the rollback strategy?

There is no universal one-click rollback for infrastructure. Revert the Git
change, review the new OpenTofu plan, and apply it. Application rollback should
use Helm/chart versioning or an application-specific playbook. Database and
stateful migrations require their own recovery design.

## 14. Frequently asked questions: security, governance and audit

### Who can approve production changes?

Users and roles should be configured so approval permission is separate from
authoring or triggering where segregation of duties is required.

### Can we prove what happened?

OpenSible records executions, statuses and logs, while Git records automation
changes. Together they provide stronger traceability than unmanaged CLI
commands. Retention and backup settings must match the organization's audit
requirements.

### Are policies preventive or only reports?

They become preventive when a pipeline is configured to stop on policy
failure. A policy report that does not block progression is only advisory.

### Can secrets be shared across projects?

Global secrets are designed for controlled reuse. Project secrets remain
scoped to one project. Prefer the narrowest scope that meets the requirement.

### Is Git allowed to contain secrets?

Only properly encrypted material such as Ansible Vault ciphertext should be
committed. Plain AWS keys, tokens, vault passwords, kubeconfigs and `.env`
files must not be committed.

### How should backups be protected?

Treat the OpenSible data volume backup as sensitive because it contains
encrypted global secrets, project credentials, vault keys, tokens and
execution history. Encrypt backups and tightly control restore access.

## 15. Frequently asked questions: stakeholders and business leaders

### What business problem does OpenSible solve?

It reduces fragmented manual infrastructure work by placing provisioning,
deployment, approval and evidence in one self-hosted workflow.

### What benefits can we demonstrate with this PoC?

- Faster repeatable EKS environment creation.
- A visible plan before money or infrastructure changes occur.
- Security policy checks before apply.
- Human approval for high-risk stages.
- Consistent application deployment after infrastructure creation.
- Central logs and execution history.
- Controlled cleanup to reduce cloud waste.
- Reusable templates instead of repeated specialist-only commands.

### Does this guarantee lower cloud cost?

No platform guarantees that. OpenSible improves visibility, repeatability and
cleanup discipline. Savings depend on architecture, policies, sizing and team
behavior.

### Does self-hosted mean there is no operational cost?

No. There is no mandatory external SaaS control plane, but the organization
still operates the server, workers, storage, backups, upgrades and security.

### Are we locked into OpenSible?

The core automation remains standard OpenTofu, Ansible, YAML, Git and shell
tooling. That reduces lock-in because the code can still be inspected and run
outside OpenSible. Pipeline definitions and OpenSible runtime records are
platform-specific.

### Is the PoC production-ready?

It proves the technical workflow and showcase value. Production adoption still
requires security review, sanitized environment configuration, backup/restore
tests, monitoring, capacity planning, network design, IAM hardening, upgrade
processes and operational ownership.

### How quickly can another application be onboarded?

If it already has good OpenTofu modules, Ansible/Helm deployment automation and
clear credentials, onboarding can focus on project, template and pipeline
configuration. Applications without automation first need that engineering
work.

### What metrics should stakeholders track?

- Lead time from approved change to deployed environment.
- Pipeline success and failure rates.
- Mean time to diagnose failed changes.
- Number of manual steps removed.
- Policy violations caught before apply.
- Percentage of changes executed through reviewed Git commits.
- Environment cleanup time and avoided idle-resource cost.

## 16. Recommended operating rules

1. Keep OpenTofu, playbooks, roles, policies and blueprint definitions in Git.
2. Require plan and policy review before production apply.
3. Separate author, operator and approver roles where appropriate.
4. Use remote encrypted OpenTofu state with locking.
5. Never commit plaintext credentials, kubeconfigs or `.env` files.
6. Back up the data volume and encryption key separately.
7. Pin and test worker tool versions before upgrades.
8. Use separate workers and credentials for production.
9. Test destroy and disaster recovery before a live demonstration.
10. Treat generated templates as reviewable code, not automatically trusted
    output.

## 17. Related documentation

- `README.md`: repository overview and quick start.
- `docs/DEMO_GUIDE.md`: detailed EKS demonstration runbook.
- `docs/demo.md`: presenter-oriented, step-by-step OpenSible capability demo.
- `docs/UPSTREAM_UPGRADE.md`: official OpenSible base and migration decisions.
- `IaC/blueprints/kubernetes/retail-store-eks/README.md`: EKS blueprint details.
- `policies/opentofu/README.md`: policy checks used by the PoC.

