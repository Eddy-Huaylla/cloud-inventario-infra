# Contributing to UPN Inventario Infrastructure

This document outlines the workflow, versioning, branching, and release standards for contributing to the **UPN Inventario Infrastructure as Code (IaC)** using Terraform and Microsoft Azure.

---

## 🌿 Branching Strategy

This repository follows the **GitFlow** branching model:

- `main` / `master` — Production-ready infrastructure code. Every release is marked with a semantic versioning tag (`*.*.*`).
- `develop` — Active integration branch for testing modules and configuration updates.
- `feature/*` — Feature branches cut from `develop` and merged back into `develop` via pull/merge request.
- `hotfix/*` — Urgent production infrastructure fixes branched directly from `main`.

---

## 🏷️ Release & Tagging Workflow (Semantic Versioning)

Infrastructure releases follow Semantic Versioning (`*.*.*`, e.g., `1.0.0`, `1.0.1`, `1.1.0`):

1. Ensure all Terraform configurations are validated and tested in `develop`.
2. Merge into `main` after review.
3. Update [`CHANGELOG.md`](./CHANGELOG.md), moving entries from `[Unreleased]` to the new release section `[X.Y.Z] - YYYY-MM-DD`.
4. Create an annotated, signed tag on `main`:
   ```bash
   git tag -s 1.0.0 -m "Release infrastructure version 1.0.0"
   ```
5. Push the tag to GitHub:
   ```bash
   git push origin 1.0.0
   ```

---

## 🔒 Configuration & Secret Management

- **Never commit `terraform.tfvars`, state files (`*.tfstate`), or credentials to Git.**
- Use `terraform/terraform.tfvars.example` as a template for local variables.
- Sensitive variables such as `sql_admin_password` must be passed via environment variables (`TF_VAR_sql_admin_password`) or local untracked `terraform.tfvars`.
- In automated CI/CD pipelines, use GitHub Secrets / Azure Key Vault or OpenID Connect (OIDC) service principals.

---

## 🛠️ Development & Validation Workflow

Before submitting a pull request, run the following validation steps inside the Dev Container:

1. **Format code:**
   ```bash
   terraform fmt -recursive
   ```
2. **Validate syntax and configuration:**
   ```bash
   terraform validate
   ```
3. **Generate plan without modifying state:**
   ```bash
   terraform plan
   ```

---

## 📝 Commit Style

Commit messages must adhere strictly to the **Conventional Commits** specification (v1.0.0):

```text
<type>(<scope>): <description>

[optional body]
```

- **Types:** `feat`, `fix`, `docs`, `style`, `refactor`, `perf`, `test`, `build`, `ci`, `chore`.
- Keep the subject line imperative, concise, and under 72 characters.
- Sign all commits using GPG (`git commit -S` or `commit.gpgsign = true`).

---

## 📋 Changelog Maintenance

This project follows [Keep a Changelog](https://keepachangelog.com/en/1.1.0/).
- Every notable change must include a bullet point under `## [Unreleased]` in [`CHANGELOG.md`](./CHANGELOG.md).
- Use standard sections: `### Added`, `### Changed`, `### Deprecated`, `### Removed`, `### Fixed`, `### Security`.
