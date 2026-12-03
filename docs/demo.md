# OpenSible and Retail Store EKS presentation demo

This is the presenter-oriented demo script for the current OpenSible platform
and the Retail Store EKS PoC. It shows native OpenSible capabilities first,
then demonstrates the custom AWS/EKS deployment created in this repository.

Use `DEMO_GUIDE.md` for deeper setup and troubleshooting. Use this file while
presenting.

## 1. Demo objective

By the end of the session, the audience should understand that OpenSible:

- provides a self-hosted UI and API for infrastructure and deployment work;
- runs standard OpenTofu and Ansible rather than replacing their code;
- uses workers to separate orchestration from execution;
- turns reusable templates and blueprints into self-service automation;
- connects plan, policy, approval, apply and application deployment stages;
- provides RBAC, secrets, logs, history, workers and API access centrally;
- can provision EKS and deploy the AWS Retail Store Sample Application;
- provides controlled destruction to reduce cloud waste.

Recommended presentation time is 25–35 minutes, excluding EKS provisioning.
Provisioning can take significantly longer, so prepare a completed run or an
existing demo cluster as a fallback.

## Tomorrow's manager and technical-lead live-demo runbook

Use this section as the primary click-by-click script. It is designed for an
audience that has never seen OpenSible. The complete capability reference and
troubleshooting material follow later in this document.

### Demo strategy for the current environment

The EKS cluster and Retail Store application already exist. Do not create a
second cluster during the meeting. Use the successful end-to-end pipeline run
to explain the real creation, and use the running environment to prove the
result.

Recommended 30-minute flow:

| Time | Show | Audience takeaway |
|---:|---|---|
| 0–3 min | Problem and architecture | OpenSible is an automation control plane |
| 3–6 min | Home, project and worker | Work is centrally organized and executed |
| 6–11 min | EKS stack wizard and blueprint | Infrastructure is reusable and self-service |
| 11–20 min | Pipeline Run #21 | Plan, policy, approval, apply and deploy are governed |
| 20–24 min | EKS and Retail Store application | The workflow produced a real working result |
| 24–28 min | Secrets, logs, RBAC and history | Operations are controlled and auditable |
| 28–30 min | Benefits, limitations and next steps | The PoC has a practical production path |

### Part 1: Start with the problem, not the UI

Say:

> Today a platform engineer may run OpenTofu, AWS CLI, kubectl, Helm and
> Ansible manually from a laptop, while approvals and evidence live in other
> systems. OpenSible puts a UI, API, reusable templates, controlled workers,
> policy checks, approvals and execution history around those standard tools.

Then state this important distinction:

> OpenSible does not replace OpenTofu, Ansible, Helm or Kubernetes. OpenTofu
> creates infrastructure, Ansible and Helm deploy/configure the application,
> and OpenSible controls who can run them, in which order, with which secrets,
> and with what audit evidence.

Show this flow on screen or explain it verbally:

```text
Developer / Platform user
          |
          v
OpenSible UI -> Pipeline -> OpenSible worker
                              |-- OpenTofu -> AWS VPC + EKS
                              |-- Conftest/OPA -> security policy checks
                              |-- Approval -> human decision
                              `-- Ansible + kubectl + Helmfile -> Retail Store
```

### Part 2: Pre-demo checks before sharing the screen

Run these privately before the meeting:

```bash
cd /home/einfochips/opensible
docker compose ps
aws sts get-caller-identity
aws eks describe-cluster \
  --region ap-south-1 \
  --name retail-store-dev-eks \
  --query 'cluster.status' \
  --output text
kubectl get nodes
kubectl get pods -A
kubectl get service ui
```

Expected results:

- the OpenSible console, server and worker are running;
- the AWS identity is the intended personal demo account;
- `retail-store-dev-eks` is `ACTIVE`;
- the node is `Ready`;
- Retail Store pods are `Running` and ready;
- the `ui` service has an external LoadBalancer hostname.

Also verify the current public IP:

```bash
curl https://checkip.amazonaws.com
```

The IP must be covered by both the EKS `Public API CIDRs` and the Retail Store
`loadBalancerSourceRanges`. The current repository permits the personal demo
IP plus the three approved office CIDRs. Never use `0.0.0.0/0` merely to make
a live demo work.

Prepare these browser tabs before screen sharing:

1. OpenSible at <http://localhost:8089>.
2. OpenSible **CI/CD → Run History**, with successful Run #21 selected.
3. AWS EKS console for `retail-store-dev-eks` in `ap-south-1`.
4. The Retail Store LoadBalancer URL.

Close terminals or tabs that expose account identifiers, credentials, `.env`,
Vault passwords, kubeconfig content or state files.

### Part 3: Explain how a new user starts from scratch

Present these as the onboarding steps a platform/application team follows.

#### Step 1: Start OpenSible and sign in

```bash
cd /home/einfochips/opensible
docker compose up -d
docker compose ps
```

Open <http://localhost:8089>, sign in and select the **Retail Store
Deployment** project.

Say:

> The console is the user experience, the server stores and orchestrates the
> desired work, and the worker executes tools in a controlled runtime.

#### Step 2: Create or select a project

For a genuinely new environment, click **New Project** and connect the Git
repository containing IaC, policies, inventories and playbooks. For tomorrow's
demo, select the existing **Retail Store Deployment** project.

Show **Project Settings** and the last Git synchronization time. Do not reveal
Git credentials.

Explain that the project is the boundary for:

- Git automation code;
- stacks and blueprints;
- inventories and playbooks;
- Vault associations;
- pipelines, runs and logs.

#### Step 3: Confirm the execution worker

Open **System → Workers** and show the online worker. Point out that this PoC's
worker contains:

- OpenTofu;
- Ansible;
- AWS CLI;
- kubectl;
- Helm and Helmfile;
- Conftest/OPA.

Say:

> Users do not need this complete toolchain installed on every laptop. The
> controlled worker provides a consistent execution environment.

#### Step 4: Store credentials and secrets safely

Open **Infrastructure → Vaults & Secrets** and show only masked metadata.

Explain:

- AWS stack credentials entered in the stack wizard are stored encrypted by
  the OpenSible server and are injected only for execution;
- the Retail Store database password is encrypted with Ansible Vault;
- plaintext secrets must never be committed to Git or shown in logs;
- production should prefer short-lived worker identity and an external secret
  manager rather than long-lived access keys.

Do not open, copy or reveal a secret during the demo.

#### Step 5: Show the ready-made EKS stack experience

Open **Cloud Provisioning → Cloud Stack**, then open `retail-store-eks`.
Explain that the current stack was created through **New Cloud Stack** using
the EKS wizard.

Walk through **Edit** without saving and show the wizard sections:

1. **Project** — environment, project name and AWS region.
2. **Credentials** — AWS access used by the controlled worker.
3. **Cluster** — Kubernetes version and IAM role choice.
4. **Networking** — VPC, public subnets, API endpoints and allowed CIDRs.
5. **Primary node group** — instance type, disk and scaling limits.
6. **Extra node groups** — optional workload-specific capacity.
7. **Review & Save** — generated stack configuration.

Use the current values as the example:

| Setting | Demo value |
|---|---|
| Stack | `retail-store-eks` |
| AWS region | `ap-south-1` |
| EKS cluster | `retail-store-dev-eks` |
| Kubernetes | `1.34` |
| VPC | `10.30.0.0/16` |
| Public subnets | `10.30.1.0/24`, `10.30.2.0/24` |
| Primary node type | `t3.medium` |
| OpenTofu backend | encrypted S3 state with DynamoDB locking |

For `Public API CIDRs`, explain the required JSON-array format without editing
the live stack:

```json
[
  "43.241.144.176/32",
  "182.76.141.104/29",
  "115.112.142.32/29",
  "14.97.73.248/29"
]
```

Click **Cancel** or **Back** so the live stack is not changed accidentally.

#### Step 6: Show reusable blueprints

Open **Infrastructure → Stack Hub Blueprints** and select the Retail Store/EKS
blueprint. Show how a platform team packages tested automation behind a form.

Say:

> The platform team authors and reviews the OpenTofu modules and Ansible
> playbooks once. Other users consume the approved blueprint instead of
> recreating automation from scratch.

Do not start another EKS build in the live demo.

#### Step 7: Show the automation code OpenSible will execute

Open **Infrastructure → Playbooks & Roles** and show:

- `retail-store-policy-check.yml` — converts the OpenTofu plan to JSON and
  evaluates OPA policies;
- `retail-store-deploy.yml` — obtains kubeconfig, validates the cluster and
  deploys with Helmfile;
- `retail-store-destroy.yml` — removes application and infrastructure safely.

Explain that OpenSible discovers and executes these Git-controlled playbooks.
The team still owns, reviews and versions its automation code.

### Part 4: Demonstrate the end-to-end deployment pipeline

Open **CI/CD → Pipelines** and select **Retail Store EKS End-to-End**. Do not
start a second infrastructure creation during tomorrow's presentation. Open
**CI/CD → Run History** and select the successful creation run (Run #21 in the
current environment).

Walk through every stage in order:

| Stage | Tool | What happened | Value demonstrated |
|---|---|---|---|
| OpenTofu Init | OpenTofu | Initialized S3 backend and providers | Repeatable execution and remote state |
| OpenTofu Validate | OpenTofu | Validated IaC syntax/configuration | Fail early before cloud changes |
| OpenTofu Plan | OpenTofu | Previewed AWS/EKS changes and cost | Visibility before action |
| Policy as Code | Conftest + OPA via Ansible | Checked the plan against Rego rules | Automated security guardrails |
| Manual Approval | OpenSible | Paused for a human decision | Separation of duties |
| OpenTofu Apply | OpenTofu | Created VPC, IAM, EKS and node group | Controlled infrastructure provisioning |
| Application Deployment | Ansible + AWS CLI + kubectl + Helmfile | Connected to EKS and deployed microservices | Infrastructure-to-application automation |

At the approval stage say:

> OpenSible did not allow Apply immediately. It first produced a plan, passed
> policy checks and waited for an authorized human approval. This is the key
> governance benefit over an engineer running `tofu apply` directly.

Show the logs without exposing secret values. Highlight timestamps, status and
the identity that approved the run.

If the audience asks for a live action, use a harmless Plan only after
confirming that the stack has no unintended change. Do not run Apply unless
the displayed plan is understood and explicitly intended.

### Part 5: Prove the result

Open the AWS EKS console and show:

- cluster `retail-store-dev-eks` is `ACTIVE`;
- Kubernetes version is `1.34`;
- managed node group is active;
- the selected region is `ap-south-1`.

Then show these commands:

```bash
kubectl get nodes
kubectl get pods -A
kubectl get services
```

Finally open the Retail Store LoadBalancer URL and browse the product catalog.

Say:

> This UI is the final output of the same governed workflow. OpenTofu created
> EKS, policy checked the proposed infrastructure, a human approved it, and
> Ansible/Helmfile deployed and validated the application.

The browser currently uses HTTP, so **Not secure** is expected. HTTPS with an
ACM certificate and an ALB/Ingress controller is a production enhancement,
not a deployment failure.

### Part 6: Show operational capabilities

Briefly visit these sections:

1. **Cloud Provisioning → Provisioning Summary** — infrastructure overview.
2. **Infrastructure → Execution History** — OpenTofu/Ansible execution logs.
3. **CI/CD → Run History** — pipeline stages, approval and final status.
4. **Infrastructure → Hosts & Groups** — Ansible inventory.
5. **Infrastructure → Vaults & Secrets** — masked secret metadata.
6. **System → Workers** — execution capacity and health.
7. **System → Users Management** — RBAC and separation of responsibilities.

Explain that these give a manager one place to answer: what changed, who ran
it, who approved it, which worker executed it, and whether it succeeded.

### Part 7: Close with business value

Use this short summary:

> The PoC turns a multi-tool EKS deployment into a repeatable self-service
> workflow. It reduces manual commands, previews cost and changes, enforces
> policy, requires approval, protects secrets, records evidence and delivers
> the application through the same controlled process.

Be accurate about tool replacement:

| Tool/process | Does OpenSible replace it? | What OpenSible adds |
|---|---|---|
| OpenTofu/Terraform | No | UI, lifecycle, worker execution, pipeline and history |
| Ansible | No | Cataloging, worker execution, secrets association and logs |
| Helm/Helmfile | No | Controlled invocation as part of a governed workflow |
| kubectl | No | Consistent worker-side Kubernetes operations |
| Jenkins/GitHub Actions | Partially | Can own infra/deployment orchestration; application build CI may remain external |
| Manual change tickets | Partially | Native approval and audit evidence reduce manual handoffs |
| Shared admin laptops | Yes, for execution | Central workers provide a controlled toolchain |

### Part 8: Do not destroy during the main demo

Show the **Retail Store EKS Destroy** pipeline definition and explain its
approval gate, but do not run it unless cleanup is explicitly scheduled after
the meeting. EKS, NAT gateways and LoadBalancers incur cost, so run the
controlled destroy workflow when the demo environment is no longer needed.

### Part 9: Likely manager and lead questions

**How long does a new deployment take?**

The OpenSible checks complete quickly, but AWS EKS control plane and node-group
creation normally make a fresh run take roughly 15–30 minutes.

**Can developers provision anything they want?**

Not when RBAC, reviewed blueprints, OPA policies and approval gates are used.
The platform team defines the permitted automation and guardrails.

**Where is state stored?**

OpenTofu state is stored in the configured S3 backend with DynamoDB locking.
OpenSible operational data is stored under its persistent `/app/data` volume,
and automation code is versioned in Git.

**Where are AWS credentials stored?**

Stack credentials entered through the UI are encrypted by the OpenSible
server. Production should move toward short-lived IAM roles/worker identity.
Never store access keys in Git.

**Are playbooks ready-made?**

OpenSible provides the reusable blueprint/template mechanism. This PoC adds
reviewed Retail Store playbooks and pipelines that become ready-made assets
for subsequent users. Organization-specific automation still needs platform
team ownership.

**What happens when a policy fails?**

The pipeline stops before approval and Apply. The user sees the failed rule in
the execution log, fixes the configuration and runs a new plan.

**Can this support production?**

The workflow demonstrates the core model. Production hardening still includes
short-lived IAM identity, external secrets, HTTPS, monitoring, backup/restore,
high availability, environment-specific workers and stronger approval/RBAC
separation.

### Part 10: Final presenter checklist

- [ ] OpenSible containers healthy
- [ ] Correct AWS account and `ap-south-1` selected
- [ ] Cluster and node group active
- [ ] Retail Store pods ready
- [ ] Application URL tested from the presentation network
- [ ] Personal/office CIDRs verified
- [ ] Successful Run #21 ready to show
- [ ] AWS/EKS and application tabs pre-opened
- [ ] No credentials, `.env`, state or Vault plaintext visible
- [ ] Destroy pipeline available but not started
- [ ] Backup screenshots available in case the network is slow

## 2. Capability map

| Capability | Native OpenSible | This PoC adds |
|---|---|---|
| Projects and Git synchronization | Yes | Repository layout and Retail Store project |
| OpenTofu stacks and lifecycle actions | Yes | Reusable AWS EKS environment |
| Ansible playbooks, roles and inventories | Yes | EKS deploy, validation and cleanup playbooks |
| Templates and blueprints | Yes | Retail Store on Amazon EKS blueprint/template |
| Pipeline engine | Yes | End-to-end create and destroy pipelines |
| Approval gates | Yes | Approval before EKS apply and destroy |
| Policy as code | Pipeline-compatible | Rego/Conftest EKS plan policies |
| Workers | Yes | AWS/EKS worker with OpenTofu, AWS CLI, kubectl, Helm and Helmfile |
| Secrets and Ansible Vault | Yes | Encrypted Retail Store database variable |
| Kubernetes deployment | Through worker automation | Helmfile-based microservice deployment and validation |
| Logs, history, API and RBAC | Yes | Used to govern and explain the demo workflow |

## 3. Presenter safety rules

Before screen sharing:

1. Use a dedicated AWS sandbox account.
2. Hide account IDs, tokens, passwords, kubeconfig content and `.env` values.
3. Never run `cat` against files under `/app/data/**/secrets/`.
4. Do not open `terraform.tfstate`, backend credentials or decrypted Vault
   content on screen.
5. Confirm the target AWS account, region and cluster name before approval.
6. Confirm that the destroy pipeline is available before creating resources.

## 4. One-time preparation

### 4.1 Configure AWS and OpenTofu

Verify the AWS identity:

```bash
aws sts get-caller-identity
```

Review and customize:

- `IaC/opentofu-eks/envs/retail-store-eks/backend.hcl`
- `IaC/opentofu-eks/envs/retail-store-eks/terraform.tfvars`
- `group_vars/all/main.yml`

The remote-state bucket and locking resources must exist before the demo.
Use the standard AWS credential chain; do not place access keys in Git.

### 4.2 Prepare local server secrets

```bash
./scripts/generate-demo-env.sh
```

If `.env` already exists, the script leaves it unchanged. Verify that it
contains strong, different values and the correct host paths:

```dotenv
AWS_CONFIG_DIR=/absolute/path/to/.aws
KUBECONFIG_DIR=/absolute/path/to/.kube
WORKER_MAX_CONCURRENCY=1
```

Do not display the actual file during the presentation.

### 4.3 Prepare the Ansible Vault variable

The deployment expects `retail_store_database_password` in the encrypted
`group_vars/all/vault.yml` file.

```bash
ansible-vault edit group_vars/all/vault.yml
```

The decrypted form contains:

```yaml
retail_store_database_password: replace-with-a-strong-demo-password
```

In OpenSible, create the matching Vault Key and associate it with the vault
file under **Infrastructure → Vaults & Secrets**.

### 4.4 Run preflight and start the platform

```bash
./scripts/demo-preflight.sh
docker compose up -d --build
docker compose ps
```

Open <http://localhost:8089> and log in. Confirm:

- the console loads;
- the server is healthy;
- `retail-store-eks-worker` is online;
- worker tags include `aws`, `eks`, `kubernetes` and `helmfile`.

## 5. Opening narrative

Use this short introduction:

> OpenSible is the automation control plane. OpenTofu remains responsible for
> infrastructure, Ansible remains responsible for configuration and
> deployment, and the worker executes those tools. OpenSible adds projects,
> templates, pipelines, approvals, secrets, RBAC, logs and auditability around
> them.

Show the architecture:

```text
User / API
    ↓
OpenSible console → OpenSible server → persistent data volume
                         ↓
                    execution worker
                 ┌───────┼───────────┐
             OpenTofu  Conftest   Ansible
                 ↓                   ↓
              AWS EKS      kubectl + Helmfile
                                      ↓
                              Retail Store app
```

## 6. Platform tour: Home and projects

1. Open **Home / Dashboard**.
2. Select the Retail Store project.
3. Explain that a project scopes its Git source, stacks, inventories,
   playbooks, pipelines, secrets and execution history.
4. Point out recent stacks and active runs.
5. Open **Infrastructure → Project Settings** and show the Git source and sync
   status without displaying credentials.

Expected message: OpenSible organizes automation around a controlled project,
not around ad-hoc commands on an engineer's laptop.

## 7. Platform tour: native infrastructure capabilities

### 7.1 Stacks and plans

1. Open **Cloud → Stacks**.
2. Open `retail-store-eks`.
3. Explain Init, Validate, Plan, Apply, Refresh and Destroy.
4. Show that Plan provides a change preview before infrastructure is changed.
5. Open **Cloud → Summary** and show previous execution status and logs.

### 7.2 Cost analysis

1. Open **Cloud → Cost Analysis**.
2. Show provider/resource estimates.
3. Explain that these are planning estimates and the AWS bill remains the
   financial source of truth.

### 7.3 Inventory, playbooks and roles

1. Open **Infrastructure → Hosts** and show inventory groups and hosts.
2. Open **Playbooks & Roles**.
3. Point out:
   - `retail-store-deploy.yml`
   - `retail-store-policy-check.yml`
   - `retail-store-destroy.yml`
   - `retail-store-eks-dependency-cleanup.yml`
4. Explain that teams still own their automation code; OpenSible discovers,
   governs and executes it.

## 8. Show ready-made automation

1. Open **Infrastructure → Blueprints**.
2. Select **Retail Store on Amazon EKS**.
3. Show its guided inputs: AWS region, EKS cluster, namespace and application
   directory.
4. Explain that the blueprint is the catalog experience and the server
   template generates the executable job.
5. Choose **Save job** to review generated YAML. Do not run it before EKS is
   ready.
6. Return to the catalog and show other available native templates without
   claiming unavailable preview cards are executable.

Expected message: a platform team can package tested automation so consumers
use a form instead of copying commands or editing complex YAML.

## 9. Demonstrate secrets safely

### 9.1 What to show in the UI

1. Open **System → Secrets Management**.
2. Show global secret types and masked metadata.
3. Open **Infrastructure → Vaults & Secrets**.
4. Show the Vault Key association and the encrypted vault file header.
5. Explain that API responses do not return normal secret material.

Do not decrypt the Retail Store password while screen sharing.

### 9.2 Explain backend storage

State the following clearly:

- global and cloud-stack secret values use AES-GCM encryption;
- project SSH/login secrets and vault key password files currently rely on
  `0600` permissions and protected volume access;
- API tokens are stored as salted hashes and are shown once;
- the Docker `opensible-data` volume contains operational records;
- Git contains automation code and only encrypted Ansible Vault ciphertext.

If an administrator wants to demonstrate storage layout, list paths only:

```bash
docker compose exec opensible-server \
  sh -lc 'find /app/data -maxdepth 5 -type f | sort'
```

Do not print secret file content.

### 9.3 Explain external secret managers

Current OpenSible does not provide an AWS Secrets Manager or Azure Key Vault
backend selector in the UI. Explain the production integration choices:

- inject OpenSible bootstrap keys from an external manager at startup;
- retrieve application secrets at job runtime using worker identity;
- use External Secrets Operator for EKS workloads; or
- implement a native OpenSible secret-provider adapter.

For this PoC, AWS IAM role plus AWS Secrets Manager is the recommended next
step. Azure requires a separate Azure-capable worker or additions to the
custom worker image.

## 10. Import the ready pipelines

In **System → API**, create a project-scoped API token. Copy it immediately;
OpenSible will not show the plaintext token again.

```bash
export OPENSIBLE_API_TOKEN='paste-token-privately'
export OPENSIBLE_PROJECT_ID='project-id'
./scripts/import-demo-pipelines.sh
unset OPENSIBLE_API_TOKEN OPENSIBLE_PROJECT_ID
```

Open **CI/CD → Pipelines** and confirm:

- **Retail Store EKS End-to-End**
- **Retail Store EKS Destroy**

Explain that the JSON files in the repository are version-controlled examples,
while imported pipeline records are stored in the project's OpenSible data.

## 11. Run the end-to-end EKS pipeline

Open **CI/CD → Pipelines**, start **Retail Store EKS End-to-End**, and narrate
each stage.

### Stage 1: OpenTofu Init

- Initializes providers and the configured remote backend.
- Demonstrates reproducible infrastructure tooling on a controlled worker.

### Stage 2: OpenTofu Validate

- Validates configuration before any cloud change.
- Stops malformed infrastructure code early.

### Stage 3: OpenTofu Plan

- Creates the proposed EKS resource change set.
- Saves the plan used by the later Apply stage.
- Review additions, updates, replacements and deletions.

### Stage 4: Policy as Code

- Reads the plan for Conftest policy evaluation.
- Runs the Rego rules under `policies/opentofu/`.
- Blocks progression if required security/resource standards fail.

### Stage 5: Manual Approval

1. Open the plan and policy logs.
2. Confirm AWS account, region, cluster name and expected resources.
3. Confirm there are no unexpected deletions.
4. Approve only after the review.

Explain that approval is a governance gate, not a replacement for technical
review.

### Stage 6: OpenTofu Apply

- Applies the reviewed saved plan.
- Creates the VPC/EKS infrastructure defined by the stack.
- Streams execution status and logs back to OpenSible.

### Stage 7: Application deployment

- Ansible validates AWS identity.
- AWS CLI generates kubeconfig for the EKS cluster.
- kubectl validates cluster connectivity.
- Helmfile deploys the Retail Store services.
- Ansible waits for workload readiness and discovers the LoadBalancer URL.

## 12. Validate the deployed application

From the worker or an authorized host:

```bash
kubectl get nodes
kubectl get pods -A
kubectl get services
```

Open the LoadBalancer URL reported by the deployment job. Demonstrate the
Retail Store UI and explain that infrastructure provisioning and application
delivery were performed by one governed workflow.

## 13. Show operations, governance and APIs

### Run history and logs

1. Open **CI/CD → Run History**.
2. Show stage status, timestamps, logs and approval state.
3. Open **Cloud → Summary** and compare infrastructure execution history.

### Workers

1. Open **System → Workers**.
2. Show the custom worker status, tags and concurrency.
3. Explain that separate workers can isolate development, production, network
   zones or cloud credentials.

### RBAC and users

1. Open **System → Users Management**.
2. Show roles and permissions.
3. Explain separation between author, operator, approver and auditor roles.

### API

1. Open **System → API**.
2. Show token lifecycle and Swagger/OpenAPI documentation.
3. Explain that external CI systems can trigger or inspect OpenSible without
   replacing all application CI/CD.

## 14. Controlled cleanup demo

Open **CI/CD → Pipelines** and run **Retail Store EKS Destroy**.

Narrate:

1. OpenTofu backend initialization.
2. Separate manual approval for destruction.
3. Kubernetes workload and LoadBalancer cleanup.
4. EKS dependency cleanup.
5. OpenTofu infrastructure destroy.

Verify after completion:

```bash
aws eks describe-cluster \
  --region ap-south-1 \
  --name retail-store-dev-eks
```

Expected result: `ResourceNotFoundException`. Also confirm that LoadBalancers,
NAT gateways and related VPC resources are gone to avoid ongoing cost.

## 15. Business-value summary

Close with these outcomes:

| Before | With OpenSible and this PoC |
|---|---|
| Engineers run disconnected local commands | One UI/API coordinates controlled workers |
| Infrastructure changes can be difficult to preview | OpenTofu plan is visible before apply |
| Security review happens late or manually | Policy checks run before approval and apply |
| Credentials are copied into scripts | Managed secrets, Vault encryption and worker identity reduce exposure |
| Deployment starts after manual handoff | Ansible deployment follows infrastructure automatically |
| Evidence is spread across terminals and CI tools | Central run status, logs and history |
| Cleanup is risky and often forgotten | Separate approved destroy workflow |
| Specialist knowledge is copied between teams | Templates and blueprints package reusable automation |

## 16. Questions to be ready for

### Does OpenSible replace OpenTofu or Ansible?

No. It orchestrates them and adds UI, workers, pipelines, approvals, secrets,
RBAC, history and API access.

### Does it replace Jenkins, GitHub Actions or GitLab CI?

It can replace infrastructure-focused pipeline steps. Application compilation,
unit testing and artifact publishing can remain in the existing CI system and
integrate with OpenSible through APIs.

### Are ready-made workflows available?

Yes. OpenSible contains templates and blueprints, and this PoC supplies two
ready pipeline definitions. Organization-specific modules, playbooks, policies
and approvals still require ownership and review.

### Where is data stored?

The Docker deployment uses the `opensible-data` volume mounted at `/app/data`.
Git remains the source for automation code. The full UI-to-storage map is in
`docs/README.md`.

### Can secrets live in AWS or Azure?

They can be fetched or injected from those services, but the current UI secret
CRUD is not natively backed by AWS Secrets Manager or Azure Key Vault. A native
backend requires an integration adapter.

### Is this production-ready?

The workflow is a strong PoC. Production requires IAM hardening, external
secret integration, backup/restore tests, monitoring, worker isolation,
retention policy, HA design and an upgrade process.

## 17. Fallback plan for a live presentation

If EKS creation cannot finish during the meeting:

1. Show a previously completed pipeline run and its logs.
2. Use an existing prepared cluster for the application deployment stage.
3. Show the saved OpenTofu plan and policy result.
4. Demonstrate the approval interaction without approving a new apply.
5. Show the ready blueprint and generated playbook.
6. End with the destroy pipeline definition without running it against the
   wrong environment.

Never bypass identity, policy or approval controls merely to keep a live demo
moving.

## 18. Final checklist

- [ ] Correct AWS account and region confirmed
- [ ] Remote OpenTofu backend reachable
- [ ] OpenSible server and console healthy
- [ ] Custom worker online with expected tags
- [ ] Retail Store project selected and synchronized
- [ ] Vault key associated without exposing its password
- [ ] Both demo pipelines imported
- [ ] Plan and policy output reviewed
- [ ] Destroy pipeline tested and ready
- [ ] Backup screenshots or completed run available
- [ ] No secrets visible in terminal history or browser tabs
