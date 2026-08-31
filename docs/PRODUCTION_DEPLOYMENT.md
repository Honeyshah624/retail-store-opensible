# OpenSible production deployment

This repository provides a hardened **single-node** production deployment in
`docker-compose.production.yml`. OpenSible currently stores control-plane data
in SQLite plus files under `/app/data`; it is therefore not safe to run multiple
server replicas against the same directory.

The existing pipeline definitions and Git-synchronized project data are not
changed. The workflow remains Init → Validate → Plan → Approval → Apply →
Application Deployment, with a separate approved cleanup/destroy pipeline.

## What changes in production

- Server and console images are pinned to the exact known-working digests.
- The custom worker base and deployment tools are version-pinned.
- The backend port is not published on the host.
- The console listens on loopback and must sit behind HTTPS.
- Host source directories, `~/.aws`, `~/.kube`, and SSH directories are not
  mounted into containers.
- The worker uses the AWS SDK credential chain and short-lived IAM role
  credentials.
- Container health checks, resource limits, PID limits and log rotation are
  enabled.
- Existing OpenTofu state remains encrypted and versioned in S3, with DynamoDB
  state locking.

## Prerequisites

1. Run the host on durable, encrypted storage and install Docker Engine with
   the Compose plugin.
2. Attach a least-privilege IAM role to the EC2 instance. If deploying with
   ECS/EKS instead, use a task role or IRSA. Do not mount a developer's
   `~/.aws` directory.
3. Permit the role to manage only the required EKS/VPC resources and the
   specific state bucket and lock table.
4. Configure a DNS name and an HTTPS load balancer or reverse proxy. Forward
   it to `127.0.0.1:8089`; do not expose port 5000.
5. Enable encrypted backups for the Docker data volume and retain the S3 state
   bucket's versioning.

## Secret preparation

Use a production secret manager to inject environment variables. For a
single-host installation, a root-readable environment file outside the Git
checkout can be used as an interim mechanism:

```bash
sudo install -d -m 0700 /etc/opensible
sudo install -m 0600 .env.production.example /etc/opensible/production.env
```

Replace every placeholder. Generate independent random values, for example:

```bash
openssl rand -base64 48
```

`GLOBAL_SECRETS_ENCRYPTION_KEY` must remain stable. Losing or changing it makes
existing encrypted OpenSible secrets unreadable. Set `ADMIN_INITIAL_PASSWORD`
only during the first bootstrap; afterwards rotate the password in the UI,
remove that variable, and restart the services.

## IAM credential flow

The production worker has no static AWS credential mount:

```text
OpenSible worker → AWS SDK credential chain → EC2/ECS/EKS IAM role
                 → short-lived STS credentials → AWS APIs
```

The role also needs access to:

- S3 bucket `opensible-tofu-state-588804759102-ap-south-1`
- State key prefix `retail-store/dev/`
- DynamoDB table `opensible-tofu-locks`

Apply least privilege to the infrastructure actions declared by the EKS stack.

## Start and verify

Build the pinned worker and validate the rendered configuration:

```bash
docker compose --env-file /etc/opensible/production.env \
  -f docker-compose.production.yml build opensible-worker

docker compose --env-file /etc/opensible/production.env \
  -f docker-compose.production.yml config --quiet

docker compose --env-file /etc/opensible/production.env \
  -f docker-compose.production.yml up -d

docker compose --env-file /etc/opensible/production.env \
  -f docker-compose.production.yml ps
```

The production definition reuses `opensible_opensible-data`, so the current
projects, UI pipeline definitions, Git sync configuration and run history are
preserved. Take a verified backup before the first cutover.

## Pipeline cutover check

Before Apply, verify:

1. Project Git pull succeeds.
2. Cloud Stack points to `IaC/opentofu-eks` and stack `retail-store-eks` exists.
3. Worker logs show IAM-role credentials are available. A safe identity check
   is `aws sts get-caller-identity`; never print credentials.
4. `tofu init` reaches the remote S3 backend and DynamoDB lock table.
5. Review the plan and use the existing manual approval gate.

## Backup and recovery

Back up all three layers:

1. Git repository: Ansible/OpenTofu source and pipeline JSON templates.
2. `opensible_opensible-data`: SQLite databases, project configuration,
   synchronized workspaces, execution history and encrypted secrets.
3. S3 state bucket: OpenTofu state versions. Keep DynamoDB for locking; it is
   not the authoritative state store.

Use filesystem/EBS snapshots only after quiescing writes or use the OpenSible
backup facility so SQLite files are consistent. Regularly test restoration on
an isolated host. Back up the encryption key separately from the encrypted
data.

`docker compose down` preserves the named volumes. Never run
`docker compose down -v` against production because it removes persistent
OpenSible data.

## Availability limitation

This setup hardens the existing application without changing its storage
engine. True multi-node high availability requires application-level support
for an external transactional database and shared/object storage. Merely
adding more server replicas to the current SQLite deployment can corrupt data
and is not supported.
