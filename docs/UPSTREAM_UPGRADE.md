# Upstream upgrade record

## Base

The upgrade branch is based on official OpenSible commit
`755666e151d35ceb90359214af8bb6af665a97e6` from
`https://github.com/opensible/opensible.git` (`upstream/main`). The original
PoC and its Git history did not share a common ancestor with the official
repository, so replacing files through a direct merge would have deleted or
obscured important EKS work.

The safe migration used an upstream-based branch and then brought back only
the Retail Store/EKS integration points. The pre-upgrade commit remains at
`backup/pre-upstream-2026-11-30`. Uncommitted pre-upgrade files were preserved
in the stash named `pre-upstream-upgrade-2026-11-30`.

## Capabilities inherited from current OpenSible

- Current console, server, API v2 and Go execution worker.
- OpenTofu stacks, planning, state, cost and policy workflows.
- Ansible jobs, inventories, roles, templates and deployment catalog.
- Blueprint Hub and YAML-driven, guided blueprint forms.
- Git-backed projects, secrets/vaults, RBAC, audit and worker management.
- Docker Compose deployment and current container build definitions.

## PoC capabilities retained

- Reusable Amazon EKS OpenTofu environment.
- Retail Store application and Helmfile deployment definition.
- AWS authentication, kubeconfig creation and Kubernetes validation playbooks.
- Policy-as-code checks for the EKS plan.
- End-to-end and destroy pipeline definitions with approval stages.
- EKS-ready worker toolchain: AWS CLI, kubectl, Helm, Helmfile, Helm Diff and
  Conftest.
- Retail Store template and Blueprint Hub card.

## Integration decisions

The latest OpenSible code is the base. Generic platform code comes from
upstream; EKS and Retail Store assets remain an example/integration layer. The
server and console use local builds so the custom template and CI/CD pages are
included. The custom worker extends the current upstream worker architecture
instead of inheriting the old published worker image.

When updating again, fetch `upstream/main`, create a new upstream-based upgrade
branch, and reapply these narrow integration points. Do not merge the old PoC
branch into upstream wholesale.
