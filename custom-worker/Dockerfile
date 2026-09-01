# Build the repository worker so local reliability fixes are included in the
# image instead of inheriting only the upstream binary.
FROM golang:1.22-bookworm AS worker-build
WORKDIR /src
COPY worker/go.mod worker/go.sum* ./
RUN go mod download
COPY worker/ ./
RUN CGO_ENABLED=0 go test ./... && \
    CGO_ENABLED=0 go build -trimpath -ldflags="-s -w" -o /out/opensible-worker ./cmd/worker

FROM docker.io/ossopensible/opensible-worker@sha256:787bae7c88ad525655f3652c98d15c9b6050fc63b6dbe6bd70ac9f80748c7751

USER root

RUN apt-get update && \
    apt-get install -y \
      ansible \
      curl \
      unzip \
      git \
      jq \
      ca-certificates \
      gnupg \
      tar \
      gzip && \
    rm -rf /var/lib/apt/lists/*

# --------------------------------------------------
# AWS CLI v2
# --------------------------------------------------
ARG AWS_CLI_VERSION=2.36.20
RUN curl -fsSL \
    "https://awscli.amazonaws.com/awscli-exe-linux-x86_64-${AWS_CLI_VERSION}.zip" \
    -o /tmp/awscliv2.zip && \
    unzip -q /tmp/awscliv2.zip -d /tmp && \
    /tmp/aws/install && \
    rm -rf /tmp/aws /tmp/awscliv2.zip

# --------------------------------------------------
# kubectl
# --------------------------------------------------
ARG KUBECTL_VERSION=v1.36.3
RUN test -n "${KUBECTL_VERSION}" && \
    curl -fsSL \
    "https://dl.k8s.io/release/${KUBECTL_VERSION}/bin/linux/amd64/kubectl" \
    -o /usr/local/bin/kubectl && \
    chmod +x /usr/local/bin/kubectl

# --------------------------------------------------
# Helm
# --------------------------------------------------
ARG HELM_VERSION=v3.18.6
RUN test -n "${HELM_VERSION}" && \
    curl -fsSL \
    "https://get.helm.sh/helm-${HELM_VERSION}-linux-amd64.tar.gz" \
    -o /tmp/helm.tar.gz && \
    tar -xzf /tmp/helm.tar.gz -C /tmp && \
    mv /tmp/linux-amd64/helm /usr/local/bin/helm && \
    chmod +x /usr/local/bin/helm && \
    rm -rf /tmp/linux-amd64 /tmp/helm.tar.gz

# --------------------------------------------------
# Helmfile
# --------------------------------------------------
ARG HELMFILE_VERSION=0.171.0
RUN test -n "${HELMFILE_VERSION}" && \
    curl -fsSL \
    "https://github.com/helmfile/helmfile/releases/download/v${HELMFILE_VERSION}/helmfile_${HELMFILE_VERSION}_linux_amd64.tar.gz" \
    -o /tmp/helmfile.tar.gz && \
    tar -xzf /tmp/helmfile.tar.gz -C /tmp && \
    mv /tmp/helmfile /usr/local/bin/helmfile && \
    chmod +x /usr/local/bin/helmfile && \
    rm -f /tmp/helmfile.tar.gz

# --------------------------------------------------
# Conftest / Open Policy Agent - Policy as Code
# --------------------------------------------------
ARG CONFTEST_VERSION=0.68.2
RUN test -n "${CONFTEST_VERSION}" && \
    curl -fsSL \
    "https://github.com/open-policy-agent/conftest/releases/download/v${CONFTEST_VERSION}/conftest_${CONFTEST_VERSION}_Linux_x86_64.tar.gz" \
    -o /tmp/conftest.tar.gz && \
    curl -fsSL \
    "https://github.com/open-policy-agent/conftest/releases/download/v${CONFTEST_VERSION}/checksums.txt" \
    -o /tmp/conftest-checksums.txt && \
    cd /tmp && \
    grep " conftest_${CONFTEST_VERSION}_Linux_x86_64.tar.gz$" conftest-checksums.txt \
      | sed "s#conftest_${CONFTEST_VERSION}_Linux_x86_64.tar.gz#conftest.tar.gz#" \
      | sha256sum -c - && \
    tar -xzf /tmp/conftest.tar.gz -C /usr/local/bin conftest && \
    chmod +x /usr/local/bin/conftest && \
    rm -f /tmp/conftest.tar.gz /tmp/conftest-checksums.txt

#--------------------------------------------------
# Helm Diff Plugin - required by Helmfile apply
# --------------------------------------------------
ARG HELM_DIFF_VERSION=v3.15.11
RUN helm plugin install https://github.com/databus23/helm-diff --version "${HELM_DIFF_VERSION}"

# The production Compose file does not mount source code from the host.
# Include the OpenTofu modules/templates required by worker executions.
COPY IaC /app/IaC

# Replace the upstream worker with the version built from this repository.
COPY --from=worker-build /out/opensible-worker /usr/local/bin/opensible-worker


# --------------------------------------------------
# Verification
# --------------------------------------------------
RUN aws --version && \
    kubectl version --client && \
    ansible-playbook --version && \
    conftest --version && \
    helm version && \
    helmfile --version && \
    helm diff version

# --------------------------------------------
