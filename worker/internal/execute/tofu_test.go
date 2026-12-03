package execute

import (
	"os"
	"path/filepath"
	"strings"
	"testing"
)

func TestConfigureStackBackendActivatesS3ForEKS(t *testing.T) {
	dir := t.TempDir()
	mustWrite := func(name, body string) {
		t.Helper()
		if err := os.WriteFile(filepath.Join(dir, name), []byte(body), 0o644); err != nil {
			t.Fatal(err)
		}
	}
	mustWrite("backend.tf", `terraform { backend "local" { path = "terraform.tfstate" } }`)
	mustWrite("backend.hcl", `bucket = "state-bucket"
key = "retail-store/dev/terraform.tfstate"
region = "ap-south-1"
`)

	if !configureStackBackend(dir, "eks", func(string) {}) {
		t.Fatal("expected configured S3 backend")
	}
	got, err := os.ReadFile(filepath.Join(dir, "backend.tf"))
	if err != nil {
		t.Fatal(err)
	}
	if !strings.Contains(string(got), `backend "s3"`) {
		t.Fatalf("backend.tf was not promoted to S3:\n%s", got)
	}
}

func TestConfigureStackBackendRejectsPlaceholderConfig(t *testing.T) {
	dir := t.TempDir()
	backend := `terraform { backend "local" { path = "terraform.tfstate" } }`
	if err := os.WriteFile(filepath.Join(dir, "backend.tf"), []byte(backend), 0o644); err != nil {
		t.Fatal(err)
	}
	if err := os.WriteFile(filepath.Join(dir, "backend.hcl"), []byte(`bucket = "REPLACE_ME_TFSTATE_BUCKET"
key = "cloud-provisioning/eks.tfstate"
region = ""
`), 0o644); err != nil {
		t.Fatal(err)
	}

	if configureStackBackend(dir, "eks", func(string) {}) {
		t.Fatal("placeholder backend configuration must not activate S3")
	}
	got, err := os.ReadFile(filepath.Join(dir, "backend.tf"))
	if err != nil {
		t.Fatal(err)
	}
	if string(got) != backend {
		t.Fatalf("local backend unexpectedly changed:\n%s", got)
	}
}
