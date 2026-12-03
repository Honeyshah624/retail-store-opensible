"""Template: deploy the AWS Retail Store sample application to an existing EKS stack.

The detailed, tested deployment logic remains in the shared task file under
``playbooks/tasks``. This template creates a small reusable wrapper so the
workflow can be launched from OpenSible's ready-made Stack Blueprints experience.
"""
from __future__ import annotations

from typing import Any, Dict

from ._common import yaml_str


TEMPLATE = {
    "id": "retail-store-eks",
    "name": "Retail Store on Amazon EKS",
    "category": "Kubernetes",
    "icon": "shopping-cart",
    "description": (
        "Deploy the AWS Retail Store sample application to an existing EKS "
        "cluster using the PoC's kubeconfig, Helmfile and validation workflow."
    ),
    "tags": ["aws", "eks", "kubernetes", "helmfile", "demo"],
    "variables": [
        {
            "name": "aws_region",
            "label": "AWS region",
            "type": "string",
            "required": True,
            "default": "ap-south-1",
        },
        {
            "name": "eks_cluster_name",
            "label": "EKS cluster name",
            "type": "string",
            "required": True,
            "default": "retail-store-dev-eks",
        },
        {
            "name": "kubernetes_namespace",
            "label": "Kubernetes namespace",
            "type": "string",
            "required": True,
            "default": "default",
        },
        {
            "name": "retail_store_app_dir",
            "label": "Retail Store application directory in the worker",
            "type": "string",
            "required": True,
            "default": "/workspace/opensible/retail-store-sample-app/src/app",
        },
        {
            "name": "pod_ready_timeout",
            "label": "Pod readiness timeout",
            "type": "string",
            "default": "600s",
        },
        {
            "name": "load_balancer_retries",
            "label": "LoadBalancer discovery attempts",
            "type": "number",
            "default": 60,
        },
        {
            "name": "load_balancer_retry_delay_seconds",
            "label": "Seconds between LoadBalancer checks",
            "type": "number",
            "default": 10,
        },
    ],
}


def suggested_filename(values: Dict[str, Any]) -> str:
    return "retail-store-eks-deploy.yml"


def render(values: Dict[str, Any], targets: Dict[str, Any]) -> str:
    """Render a wrapper around the canonical Retail Store deployment playbook."""
    del targets  # The canonical playbook intentionally executes on the worker.

    region = str(values.get("aws_region", "ap-south-1")).strip() or "ap-south-1"
    cluster = str(values.get("eks_cluster_name", "retail-store-dev-eks")).strip()
    namespace = str(values.get("kubernetes_namespace", "default")).strip() or "default"
    app_dir = str(
        values.get(
            "retail_store_app_dir",
            "/workspace/opensible/retail-store-sample-app/src/app",
        )
    ).strip()
    pod_timeout = str(values.get("pod_ready_timeout", "600s")).strip() or "600s"

    if not cluster:
        raise ValueError("eks_cluster_name is required")
    if not app_dir:
        raise ValueError("retail_store_app_dir is required")

    try:
        lb_retries = max(1, int(values.get("load_balancer_retries", 60)))
        lb_delay = max(1, int(values.get("load_balancer_retry_delay_seconds", 10)))
    except (TypeError, ValueError) as exc:
        raise ValueError("LoadBalancer retry values must be integers") from exc

    return "\n".join(
        [
            "---",
            "# Rendered from template: Retail Store on Amazon EKS",
            "# The database password is loaded from group_vars/all/vault.yml.",
            "- name: Deploy Retail Store application to Amazon EKS",
            "  hosts: local",
            "  connection: local",
            "  gather_facts: false",
            "  vars:",
            f"    aws_region: {yaml_str(region)}",
            f"    eks_cluster_name: {yaml_str(cluster)}",
            f"    kubernetes_namespace: {yaml_str(namespace)}",
            f"    retail_store_app_dir: {yaml_str(app_dir)}",
            f"    pod_ready_timeout: {yaml_str(pod_timeout)}",
            f"    load_balancer_retries: {lb_retries}",
            f"    load_balancer_retry_delay_seconds: {lb_delay}",
            "  tasks:",
            "    - name: Run the shared Retail Store EKS deployment tasks",
            "      ansible.builtin.include_tasks:",
            "        file: /workspace/opensible/playbooks/tasks/retail-store-deploy.yml",
            "",
        ]
    )
