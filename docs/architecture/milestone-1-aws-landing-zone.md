# Architecture — Milestone 1: AWS Production Landing Zone

## Overview

This document describes the AWS infrastructure architecture for the Masach Platform.

## Architecture Diagram

```
                          ┌─────────────────┐
                          │   CloudFront     │
                          │   (Optional)     │
                          └────────┬────────┘
                                   │
                          ┌────────▼────────┐
                          │  AWS WAFv2      │
                          └────────┬────────┘
                                   │
                    ┌──────────────▼──────────────┐
                    │  Application Load Balancer   │
                    │  (HTTPS only, TLS 1.3)       │
                    └──────┬──────────────┬────────┘
                           │              │
              ┌────────────▼──┐      ┌────▼────────────┐
              │  Private Subnet│      │  Private Subnet  │
              │   us-east-1a  │      │   us-east-1b     │
              │               │      │                  │
              │  ┌──────────┐ │      │  ┌──────────┐   │
              │  │  EC2 /   │ │      │  │  EC2 /   │   │
              │  │  ASG     │ │      │  │  ASG     │   │
              │  └────┬─────┘ │      │  └────┬─────┘   │
              └───────┼───────┘      └───────┼──────────┘
                      │                      │
              ┌───────▼──────────────────────▼──────────┐
              │           Data Layer                     │
              │                                          │
              │  ┌──────────────┐  ┌──────────────────┐ │
              │  │ RDS MySQL    │  │   ElastiCache    │ │
              │  │ Primary      │  │   Redis          │ │
              │  │      ↓       │  └──────────────────┘ │
              │  │ RDS Replica  │                        │
              │  └──────────────┘                        │
              └──────────────────────────────────────────┘
                                   │
              ┌────────────────────▼─────────────────────┐
              │               S3 Storage                  │
              │  ┌────────────┐  ┌────────────────────┐  │
              │  │   Assets   │  │      Backups       │  │
              │  └────────────┘  └────────────────────┘  │
              └───────────────────────────────────────────┘
```

## Network Layout

| Subnet Type | CIDR | AZ | Purpose |
|---|---|---|---|
| Public 1 | 10.0.1.0/24 | us-east-1a | ALB, NAT Gateway |
| Public 2 | 10.0.2.0/24 | us-east-1b | ALB, NAT Gateway |
| Public 3 | 10.0.3.0/24 | us-east-1c | ALB, NAT Gateway |
| Private 1 | 10.0.10.0/24 | us-east-1a | EC2, RDS, Cache |
| Private 2 | 10.0.11.0/24 | us-east-1b | EC2, RDS, Cache |
| Private 3 | 10.0.12.0/24 | us-east-1c | EC2, RDS, Cache |

## Security Model

### Traffic Flow
1. Internet → WAF → ALB (ports 80/443 only)
2. HTTP port 80 → 301 redirect to HTTPS
3. ALB → EC2 (port 80, from ALB SG only)
4. EC2 → RDS (port 3306, from Web SG only)
5. EC2 → Redis (port 6379, from Web SG only)

### Encryption
- All data in transit: TLS 1.3 (TLS 1.2 min)
- RDS: Encrypted at rest (AES-256)
- S3: SSE-AES256
- EBS volumes: Encrypted

### Access Control
- No SSH or RDP ingress or egress across public and private subnets (SSH blocked at security group layer; both inbound and outbound TCP 22 and 3389 denied at NACL layer; SSM Session Manager only)
- IMDSv2 enforced on all EC2 instances
- Least-privilege IAM roles

## High Availability

| Component | HA Strategy |
|---|---|
| ALB | Managed, multi-AZ |
| EC2 | ASG across 3 AZs, min 2 instances |
| RDS | Multi-AZ with automatic failover |
| Redis | (ElastiCache replication group) |
| NAT | One NAT Gateway per AZ |

## Auto Scaling

- **Scale out trigger**: CPU > 70% for 2 minutes
- **Minimum instances**: 2
- **Maximum instances**: 6
- **Cooldown**: 300 seconds
- **Deployment**: Rolling (50% min healthy)

## Failure Scenarios & Recovery

| Scenario | Detection | Recovery |
|---|---|---|
| Web server crash | ALB health check (30s) | ASG replaces instance |
| DB primary failure | RDS Multi-AZ automatic | Failover to replica (~60s) |
| AZ outage | ALB + ASG | Traffic rerouted to healthy AZ |
| High CPU | CloudWatch alarm | ASG scales out |
| SSL expiry | Cloudwatch + ACM | ACM auto-renews |

## Cost Estimate (prod, us-east-1)

| Resource | Type | Est. Monthly |
|---|---|---|
| EC2 (2x t3.medium) | On-Demand | ~$60 |
| ALB | Standard | ~$25 |
| RDS MySQL (db.t3.medium, Multi-AZ) | On-Demand | ~$100 |
| NAT Gateways (3x) | Standard | ~$100 |
| S3 + Data transfer | Standard | ~$10 |
| **Total** | | **~$295/mo** |
