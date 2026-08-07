# 🏗️ Masach Platform

> A production-grade DevOps platform built across 10 milestones — from AWS Landing Zone to a full Mini Cloud.

[![Milestone 1](https://img.shields.io/badge/Milestone%201-AWS%20Landing%20Zone-orange?style=for-the-badge&logo=amazonaws)](./terraform/)
[![Terraform](https://img.shields.io/badge/IaC-Terraform-7B42BC?style=for-the-badge&logo=terraform)](./terraform/)
[![Ansible](https://img.shields.io/badge/Config-Ansible-EE0000?style=for-the-badge&logo=ansible)](./ansible/)
[![Kubernetes](https://img.shields.io/badge/Orchestration-Kubernetes-326CE5?style=for-the-badge&logo=kubernetes)](./kubernetes/)

---

## 🗺️ Milestones

| # | Milestone | Status | Tech |
|---|---|---|---|
| 1 | 🏗️ AWS Production Landing Zone | 🚧 In Progress | Terraform, AWS |
| 2 | 🛒 Enterprise E-Commerce Platform | ⏳ Planned | Nginx, PHP-FPM, MariaDB, Redis, Ansible |
| 3 | 👁️ Observability Platform | ⏳ Planned | Prometheus, Grafana, Loki, Tempo |
| 4 | ☸️ Production Kubernetes Platform | ⏳ Planned | k3s, ArgoCD, Helm, Harbor |
| 5 | 🔄 CI/CD Platform | ⏳ Planned | GitHub Actions, SonarQube, Trivy |
| 6 | 🔐 Secure Linux Platform | ⏳ Planned | SELinux, Wazuh, AIDE, Lynis |
| 7 | 💾 Backup & DR Platform | ⏳ Planned | Restic, S3, Runbooks |
| 8 | ⚙️ Infrastructure Automation | ⏳ Planned | Terraform Modules, Ansible Roles |
| 9 | 🔄 High Availability Platform | ⏳ Planned | HAProxy, Keepalived, Galera |
| 10 | 🌩️ Mini Cloud (Capstone) | ⏳ Planned | Everything unified |

---

## 📁 Repository Structure

```
masach-platform/
├── terraform/              # Milestone 1, 2, 8, 10
│   ├── modules/            # Reusable Terraform modules
│   │   ├── vpc/
│   │   ├── ec2/
│   │   ├── rds/
│   │   ├── alb/
│   │   ├── iam/
│   │   ├── security/
│   │   ├── ecr/
│   │   └── s3/
│   └── environments/       # Per-environment configs
│       ├── dev/
│       ├── staging/
│       └── prod/
├── ansible/                # Milestone 2, 6, 8, 9
│   └── roles/
├── kubernetes/             # Milestone 4, 10
├── monitoring/             # Milestone 3, 10
├── ci-cd/                  # Milestone 5
├── security/               # Milestone 6
├── docs/
│   ├── architecture/
│   ├── runbooks/
│   └── DR/
└── README.md
```

---

## 🚀 Quick Start

### Prerequisites
- AWS CLI configured (`aws configure`)
- Terraform >= 1.5.0
- Ansible >= 2.14
- kubectl >= 1.28

### Milestone 1 — AWS Landing Zone
```bash
cd terraform/environments/prod
terraform init
terraform plan
terraform apply
```

---

## 📖 Documentation

- [Architecture](./docs/architecture/)
- [Runbooks](./docs/runbooks/)
- [Disaster Recovery](./docs/DR/)

---

## 🔗 References

- [AWS Well-Architected Framework](https://docs.aws.amazon.com/wellarchitected/latest/framework/welcome.html)
- [Google SRE Books](https://sre.google/books/)
- [The Twelve-Factor App](https://12factor.net/)
- [Terraform Best Practices](https://www.terraform-best-practices.com/)
- [Kubernetes Docs](https://kubernetes.io/docs/)

---

*Built by [Manish-Shivade](https://github.com/Manish-Shivade) — Masach-OPS*
