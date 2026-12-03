from __future__ import annotations

import unittest

from templates import get_template, render_template


class RetailStoreTemplateTests(unittest.TestCase):
    def test_template_is_registered(self) -> None:
        template = get_template("retail-store-eks")
        self.assertIsNotNone(template)
        self.assertEqual(template["category"], "Kubernetes")

    def test_rendered_wrapper_uses_supplied_cluster(self) -> None:
        result = render_template(
            "retail-store-eks",
            {
                "aws_region": "us-west-2",
                "eks_cluster_name": "showcase-eks",
                "kubernetes_namespace": "retail-store",
            },
            {},
        )

        self.assertEqual(result["filename"], "retail-store-eks-deploy.yml")
        self.assertIn("hosts: local", result["yaml"])
        self.assertIn(
            "file: /workspace/opensible/playbooks/tasks/retail-store-deploy.yml",
            result["yaml"],
        )
        self.assertIn('aws_region: "us-west-2"', result["yaml"])
        self.assertIn('eks_cluster_name: "showcase-eks"', result["yaml"])
        self.assertIn('kubernetes_namespace: "retail-store"', result["yaml"])

    def test_cluster_name_is_required(self) -> None:
        with self.assertRaisesRegex(ValueError, "eks_cluster_name is required"):
            render_template("retail-store-eks", {"eks_cluster_name": ""}, {})

    def test_retry_values_must_be_numbers(self) -> None:
        with self.assertRaisesRegex(ValueError, "retry values must be integers"):
            render_template(
                "retail-store-eks",
                {
                    "eks_cluster_name": "showcase-eks",
                    "load_balancer_retries": "many",
                },
                {},
            )


if __name__ == "__main__":
    unittest.main()
