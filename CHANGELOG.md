# Changelog

All notable changes to this project will be documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.1.0/),
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [Unreleased]

### Added
- Output `BACKEND_API_URL` and `AZURE_STORAGE_CONNECTION_STRING` in `scripts/get-cicd-secrets.sh` for frontend CI/CD configuration.

## [0.1.0] - 2026-11-06

### Added
- Initial release of the Infrastructure as Code (IaC) for UPN Inventario deployed on Microsoft Azure using Terraform.
- Azure Resource Group provisioning (`rg-upn-inventario`) in the `mexicocentral` region (compatible with Azure for Students).
- Azure App Service Plan (`F1` Free Tier) and Linux Web App (`api-upninventario2026`) configured for .NET 8 runtime.
- Azure SQL Server and Database (`BD_INVENTARIO_UPN`) on `Basic` tier with LRS backup configuration.
- Automated SQL database seeding script (`scripts/seed-sql.sh`) initializing schema, 11 stored procedures, and test data.
- Azure Storage Account static website (`stupninventario2026web`) hosting for the Flutter Web frontend.
- Dedicated Dev Container with Terraform CLI, Azure CLI, and SQL tools preconfigured.
- Automated laboratory lifecycle management scripts (`deploy-lab.sh`, `destroy-lab.sh`, `output-summary.sh`).
- Project documentation including `CONTRIBUTING.md`, `DEVELOPMENT.md`, and `RUNBOOK.md`.

### Fixed
- Auto-download standalone `go-sqlcmd` binary in `seed-sql.sh` to prevent silent seed failures.
- Update Dev Container configuration to install `sqlcmd` directly without external APT dependencies.
