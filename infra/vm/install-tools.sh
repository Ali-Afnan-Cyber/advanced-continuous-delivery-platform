#!/usr/bin/env bash
# Installs Docker (for Floci only), Terraform, AWS CLI v2 and kubeseal on the VM.
# Safe to re-run: each step is skipped when the tool is already there.
set -euo pipefail

TERRAFORM_VERSION="1.16.6"
KUBESEAL_VERSION="0.40.0"
GITLEAKS_VERSION="8.30.1"
KUBECONFORM_VERSION="0.8.0"
TFLINT_VERSION="0.64.0"
KUBE_LINTER_VERSION="0.8.3"
HADOLINT_VERSION="2.15.1"
ARGOCD_VERSION="3.6.7"

log() { echo "[install-tools] $*"; }
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT

command -v curl >/dev/null && command -v unzip >/dev/null \
  || sudo apt-get install -y curl unzip ca-certificates

install_docker() {
  if command -v docker >/dev/null 2>&1; then
    log "docker already installed: $(docker --version)"
    return
  fi
  curl -fsSL https://get.docker.com -o "$tmp/get-docker.sh"
  sudo sh "$tmp/get-docker.sh"
  sudo usermod -aG docker "$USER"
  log "docker installed: $(docker --version)"
}

install_terraform() {
  if terraform version 2>/dev/null | grep -q "v${TERRAFORM_VERSION}"; then
    log "terraform already at v${TERRAFORM_VERSION}"
    return
  fi
  local zip="terraform_${TERRAFORM_VERSION}_linux_amd64.zip"
  local base="https://releases.hashicorp.com/terraform/${TERRAFORM_VERSION}"
  curl -fsSL -o "$tmp/$zip" "$base/$zip"
  curl -fsSL -o "$tmp/terraform.sums" "$base/terraform_${TERRAFORM_VERSION}_SHA256SUMS"
  (cd "$tmp" && grep " ${zip}\$" terraform.sums | sha256sum -c -)
  sudo unzip -o "$tmp/$zip" terraform -d /usr/local/bin
  log "terraform installed: $(terraform version | head -1)"
}

install_awscli() {
  if aws --version 2>/dev/null | grep -q "aws-cli/2\."; then
    log "awscli already installed: $(aws --version)"
    return
  fi
  local zip="awscliv2.zip"
  curl -fsSL -o "$tmp/$zip" "https://awscli.amazonaws.com/awscli-exe-linux-x86_64.zip"
  unzip -q "$tmp/$zip" -d "$tmp"
  sudo "$tmp/aws/install" --update
  log "awscli installed: $(aws --version)"
}

install_kubeseal() {
  if kubeseal --version 2>/dev/null | grep -q "${KUBESEAL_VERSION}"; then
    log "kubeseal already at ${KUBESEAL_VERSION}"
    return
  fi
  local tgz="kubeseal-${KUBESEAL_VERSION}-linux-amd64.tar.gz"
  local base="https://github.com/bitnami-labs/sealed-secrets/releases/download/v${KUBESEAL_VERSION}"
  curl -fsSL -o "$tmp/$tgz" "$base/$tgz"
  curl -fsSL -o "$tmp/kubeseal.sums" "$base/kubeseal-${KUBESEAL_VERSION}-checksums.txt"
  (cd "$tmp" && grep " ${tgz}\$" kubeseal.sums | sha256sum -c -)
  tar -xzf "$tmp/$tgz" -C "$tmp" kubeseal
  sudo install -m 755 "$tmp/kubeseal" /usr/local/bin/kubeseal
  log "kubeseal installed: $(kubeseal --version)"
}

# Each release ships a checksum file, except kube-linter, so its hash is pinned here.
install_gitleaks() {
  if gitleaks version 2>/dev/null | grep -q "${GITLEAKS_VERSION}"; then
    log "gitleaks already at ${GITLEAKS_VERSION}"
    return
  fi
  local tgz="gitleaks_${GITLEAKS_VERSION}_linux_x64.tar.gz"
  local base="https://github.com/gitleaks/gitleaks/releases/download/v${GITLEAKS_VERSION}"
  curl -fsSL -o "$tmp/$tgz" "$base/$tgz"
  curl -fsSL -o "$tmp/gitleaks.sums" "$base/gitleaks_${GITLEAKS_VERSION}_checksums.txt"
  (cd "$tmp" && grep " ${tgz}\$" gitleaks.sums | sha256sum -c -)
  tar -xzf "$tmp/$tgz" -C "$tmp" gitleaks
  sudo install -m 755 "$tmp/gitleaks" /usr/local/bin/gitleaks
  log "gitleaks installed: $(gitleaks version)"
}

install_kubeconform() {
  if kubeconform -v 2>/dev/null | grep -q "v${KUBECONFORM_VERSION}"; then
    log "kubeconform already at v${KUBECONFORM_VERSION}"
    return
  fi
  local tgz="kubeconform-linux-amd64.tar.gz"
  local base="https://github.com/yannh/kubeconform/releases/download/v${KUBECONFORM_VERSION}"
  curl -fsSL -o "$tmp/$tgz" "$base/$tgz"
  curl -fsSL -o "$tmp/kubeconform.sums" "$base/CHECKSUMS"
  (cd "$tmp" && grep " ${tgz}\$" kubeconform.sums | sha256sum -c -)
  tar -xzf "$tmp/$tgz" -C "$tmp" kubeconform
  sudo install -m 755 "$tmp/kubeconform" /usr/local/bin/kubeconform
  log "kubeconform installed: $(kubeconform -v)"
}

install_tflint() {
  if tflint --version 2>/dev/null | grep -q "${TFLINT_VERSION}"; then
    log "tflint already at ${TFLINT_VERSION}"
    return
  fi
  local zip="tflint_linux_amd64.zip"
  local base="https://github.com/terraform-linters/tflint/releases/download/v${TFLINT_VERSION}"
  curl -fsSL -o "$tmp/$zip" "$base/$zip"
  curl -fsSL -o "$tmp/tflint.sums" "$base/checksums.txt"
  (cd "$tmp" && grep " ${zip}\$" tflint.sums | sha256sum -c -)
  sudo unzip -o "$tmp/$zip" tflint -d /usr/local/bin
  log "tflint installed: $(tflint --version | head -1)"
}

install_kube_linter() {
  if kube-linter version 2>/dev/null | grep -q "${KUBE_LINTER_VERSION}"; then
    log "kube-linter already at ${KUBE_LINTER_VERSION}"
    return
  fi
  local tgz="kube-linter-linux.tar.gz"
  curl -fsSL -o "$tmp/$tgz" \
    "https://github.com/stackrox/kube-linter/releases/download/v${KUBE_LINTER_VERSION}/$tgz"
  echo "1a6d8419b11971372971fdbc22682b684ebfb7cf1c39591662d1b6ca736c41df  $tmp/$tgz" | sha256sum -c -
  tar -xzf "$tmp/$tgz" -C "$tmp" kube-linter
  sudo install -m 755 "$tmp/kube-linter" /usr/local/bin/kube-linter
  log "kube-linter installed: $(kube-linter version)"
}

install_hadolint() {
  if hadolint --version 2>/dev/null | grep -q "${HADOLINT_VERSION}"; then
    log "hadolint already at ${HADOLINT_VERSION}"
    return
  fi
  local bin="hadolint-linux-x86_64"
  local base="https://github.com/hadolint/hadolint/releases/download/v${HADOLINT_VERSION}"
  curl -fsSL -o "$tmp/$bin" "$base/$bin"
  curl -fsSL -o "$tmp/hadolint.sums" "$base/checksums.sha256"
  (cd "$tmp" && grep " \*${bin}\$" hadolint.sums | sha256sum -c -)
  sudo install -m 755 "$tmp/$bin" /usr/local/bin/hadolint
  log "hadolint installed: $(hadolint --version)"
}

install_argocd() {
  if argocd version --client 2>/dev/null | grep -q "v${ARGOCD_VERSION}"; then
    log "argocd already at v${ARGOCD_VERSION}"
    return
  fi
  local bin="argocd-linux-amd64"
  local base="https://github.com/argoproj/argo-cd/releases/download/v${ARGOCD_VERSION}"
  curl -fsSL -o "$tmp/$bin" "$base/$bin"
  curl -fsSL -o "$tmp/argocd.sums" "$base/cli_checksums.txt"
  (cd "$tmp" && grep " ${bin}\$" argocd.sums | sha256sum -c -)
  sudo install -m 755 "$tmp/$bin" /usr/local/bin/argocd
}

install_quality() {
  install_gitleaks
  install_kubeconform
  install_tflint
  install_kube_linter
  install_hadolint
}

# Git runs hooks from scripts/hooks, so the hook is versioned with the repo.
set_hooks_path() {
  git -C "$(dirname "$0")/../.." config core.hooksPath scripts/hooks
  log "git hooks path set to scripts/hooks"
}

# CI mode: only what the infra checks workflow needs. No Docker, AWS CLI or kubeseal.
# This sits after every function is defined, so all of them exist when it runs.
if [ "${1:-}" = "ci" ]; then
  install_terraform
  install_quality
  exit 0
fi

install_docker
install_terraform
install_awscli
install_kubeseal
install_argocd
install_quality
set_hooks_path
log "done. If docker was just installed, run: newgrp docker"
