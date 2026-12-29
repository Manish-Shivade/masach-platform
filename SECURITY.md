# Security Policy

## Reporting a Vulnerability

Please do **not** open a public issue for security vulnerabilities, exposed credentials, or misconfigurations that could expose cloud resources.

Report issues privately through GitHub's **Report a vulnerability** button on the **Security** tab with:
- The affected file or Terraform module
- A sanitized description of the risk or reproduction steps
- Any suggested remediation

## Scope

- IAM over-privilege, network exposure, or encryption gaps in `terraform/`
- CI/CD privilege escalation, script injection, or secret-handling issues in `.github/workflows/`
- Accidentally committed credentials, state files, or account identifiers

This is a portfolio / infrastructure-as-code repository and does not run a bug bounty program.
