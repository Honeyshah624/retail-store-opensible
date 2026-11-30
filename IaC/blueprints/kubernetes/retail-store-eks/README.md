# Retail Store on Amazon EKS blueprint

This blueprint deploys the AWS Retail Store Sample Application to an EKS
cluster that has already been provisioned by the `retail-store-eks` OpenTofu
stack.

It demonstrates a ready-made OpenSible template backed by the PoC's tested
automation:

- AWS identity validation
- EKS kubeconfig generation
- Kubernetes connectivity checks
- Helmfile deployment
- Pod readiness validation
- AWS LoadBalancer URL discovery

## Use from OpenSible

1. Open **Infrastructure → Templates → Stack Blueprints**.
2. Select **Retail Store on Amazon EKS**.
3. Confirm the region, cluster name and worker application path.
4. Choose **Save job** to review it or **Run once** to execute it.

The worker must have AWS CLI, kubectl, Helm and Helmfile. AWS credentials must
be available to the worker, and `retail_store_database_password` must be stored
in the encrypted project vault variables.

## Direct validation

```bash
ansible-playbook --syntax-check -i inventory.yml \
  IaC/blueprints/kubernetes/retail-store-eks/playbook.yml
```
