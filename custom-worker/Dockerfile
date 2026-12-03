# syntax=docker/dockerfile:1.6

# Build the current OpenSible worker so the showcase follows the latest worker
# protocol and execution engine instead of an older published worker image.
FROM golang:1.25-alpine3.24 AS worker-build
WORKDIR /src
COPY worker/go.mod worker/go.sum* ./
RUN go mod download
COPY worker/ ./
ENV CGO_ENABLED=0
RUN go test ./... && \
    go build -trimpath -ldflags="-s -w" -o /out/opensible-worker ./cmd/worker

# Keep the same OpenTofu version and installation model as the upstream worker.
FROM alpine:3.24 AS tofu
ARG OPENTOFU_VERSION=1.8.4
RUN set -eux; \
    apk add --no-cache curl unzip; \
    case "$(uname -m)" in \
      x86_64) tofu_arch=amd64 ;; \
      aarch64) tofu_arch=arm64 ;; \
      *) echo "unsupported architecture: $(uname -m)" >&2; exit 1 ;; \
    esac; \
    curl -fsSL -o /tmp/tofu.zip \
      "https://github.com/opentofu/opentofu/releases/download/v${OPENTOFU_VERSION}/tofu_${OPENTOFU_VERSION}_linux_${tofu_arch}.zip"; \
    unzip -o /tmp/tofu.zip -d /usr/local/bin tofu; \
    chmod +x /usr/local/bin/tofu

FROM python:3.14-alpine3.24

ARG ANSIBLE_CORE_VERSION=2.21.3
ARG KUBECTL_VERSION=v1.36.3
ARG HELM_VERSION=v3.18.6
ARG HELMFILE_VERSION=0.171.0
ARG CONFTEST_VERSION=0.68.2
ARG HELM_DIFF_VERSION=v3.15.11

WORKDIR /app

# AWS CLI is installed from Alpine so the image works on both amd64 and arm64.
RUN apk add --no-cache \
      aws-cli bash ca-certificates curl git gzip iputils jq net-tools \
      openssh-client sshpass tar unzip

RUN pip install --no-cache-dir "ansible-core==${ANSIBLE_CORE_VERSION}" passlib

ENV ANSIBLE_COLLECTIONS_PATH=/usr/share/ansible/collections
RUN ansible-galaxy collection install \
      ansible.posix:==1.5.4 \
      community.general:==9.5.0 \
      community.docker:==3.13.0 \
      ansible.utils:==5.1.2 \
      kubernetes.core \
      -p /usr/share/ansible/collections && \
    rm -rf /root/.ansible/tmp

RUN set -eux; \
    case "$(uname -m)" in \
      x86_64) binary_arch=amd64; conftest_arch=x86_64 ;; \
      aarch64) binary_arch=arm64; conftest_arch=arm64 ;; \
      *) echo "unsupported architecture: $(uname -m)" >&2; exit 1 ;; \
    esac; \
    curl -fsSL \
      "https://dl.k8s.io/release/${KUBECTL_VERSION}/bin/linux/${binary_arch}/kubectl" \
      -o /usr/local/bin/kubectl; \
    curl -fsSL \
      "https://get.helm.sh/helm-${HELM_VERSION}-linux-${binary_arch}.tar.gz" \
      -o /tmp/helm.tar.gz; \
    tar -xzf /tmp/helm.tar.gz -C /tmp; \
    mv "/tmp/linux-${binary_arch}/helm" /usr/local/bin/helm; \
    curl -fsSL \
      "https://github.com/helmfile/helmfile/releases/download/v${HELMFILE_VERSION}/helmfile_${HELMFILE_VERSION}_linux_${binary_arch}.tar.gz" \
      -o /tmp/helmfile.tar.gz; \
    tar -xzf /tmp/helmfile.tar.gz -C /usr/local/bin helmfile; \
    curl -fsSL \
      "https://github.com/open-policy-agent/conftest/releases/download/v${CONFTEST_VERSION}/conftest_${CONFTEST_VERSION}_Linux_${conftest_arch}.tar.gz" \
      -o /tmp/conftest.tar.gz; \
    tar -xzf /tmp/conftest.tar.gz -C /usr/local/bin conftest; \
    chmod +x /usr/local/bin/kubectl /usr/local/bin/helm \
      /usr/local/bin/helmfile /usr/local/bin/conftest; \
    rm -rf /tmp/linux-* /tmp/*.tar.gz

RUN helm plugin install https://github.com/databus23/helm-diff \
      --version "${HELM_DIFF_VERSION}"

COPY --from=tofu /usr/local/bin/tofu /usr/local/bin/tofu
COPY --from=worker-build /out/opensible-worker /usr/local/bin/opensible-worker
COPY IaC /app/IaC

RUN mkdir -p /app/data && \
    aws --version && \
    tofu version && \
    kubectl version --client && \
    ansible-playbook --version && \
    conftest --version && \
    helm version && \
    helmfile --version && \
    helm diff version

ENV WORKER_SERVER_URL=http://127.0.0.1:5000
ENV DATA_DIR=/app/data

CMD ["opensible-worker", "--poll-interval", "5", "--max-concurrency", "1"]
