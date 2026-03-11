# SQL Server Database Deployment Platform

A reusable platform for automating SQL Server database deployments using GitLab CI/CD.
Built for DBAs transitioning into Database DevOps / Platform Engineering.

## Repository Structure

```
.
├── .gitlab-ci.yml                  # PROJECT config (3 variables — that's it)
├── migrations/                     # Your SQL migration scripts
│   └── V001__create_customers_table.sql
├── rollback/                       # Matching rollback scripts
│   └── R001__drop_customers_table.sql
├── scripts/                        # PLATFORM tools (bash + PowerShell)
│   ├── test-sql-syntax.sh          # Lints SQL files
│   ├── run-migration.sh            # Executes migrations via sqlcmd
│   ├── run-rollback.sh             # Executes rollbacks via sqlcmd
│   ├── verify-deployment.sh        # Post-deployment health checks
│   ├── notify.sh                   # Deployment notifications
│   ├── Test-SqlSyntax.ps1          # PowerShell versions (for Windows runners)
│   ├── Run-Migration.ps1
│   └── Run-Rollback.ps1
├── pipeline/
│   ├── database-deploy.yml         # PLATFORM template (reusable pipeline)
│   └── templates.yml               # Legacy templates (kept for reference)
├── docs/
│   ├── platform-guide.md           # How the platform works
│   ├── new-project-checklist.md    # Checklist for new database projects
│   ├── runbook.md                  # Operational procedures
│   ├── security-controls.md        # DevSecOps controls
│   ├── getting-started.md          # Setup guide
│   └── naming-conventions.md       # File naming rules
└── README.md
```

## Platform vs Project

| Layer | File | Who maintains it | Changes when |
|---|---|---|---|
| **Platform** | `pipeline/database-deploy.yml` | Platform team | Improving the pipeline |
| **Platform** | `scripts/*.sh` | Platform team | Adding features or fixing bugs |
| **Project** | `.gitlab-ci.yml` | Project team | Every deployment (3 variables) |
| **Project** | `migrations/*.sql` | Project team | Every database change |
| **Project** | `rollback/*.sql` | Project team | Every database change |

## Quick Start

### Deploy a SQL Change

1. Update `.gitlab-ci.yml` with your migration details:
   ```yaml
   variables:
     MIGRATION_FILE: "migrations/V001__create_customers_table.sql"
     ROLLBACK_FILE: "rollback/R001__drop_customers_table.sql"
     VERIFY_QUERY: "SELECT COUNT(*) FROM INFORMATION_SCHEMA.TABLES WHERE TABLE_NAME='Customers'"
   ```

2. Push:
   ```bash
   git add migrations/ rollback/ .gitlab-ci.yml
   git commit -m "Add V001 create customers table"
   git push
   ```

3. Pipeline runs automatically:
   ```
   Lint → Dry Run → Deploy Dev + Verify → Deploy Test (manual) + Verify → Deploy Prod (manual) + Verify
   ```

### Set Up a New Database Project

See [docs/new-project-checklist.md](docs/new-project-checklist.md).

## Pipeline Flow

| Stage | What It Does | Automatic? |
|---|---|---|
| **Lint** | Checks naming, no USE statements, rollback exists | Yes |
| **Dry Run** | Parses SQL without executing | Yes |
| **Deploy Dev** | Runs migration → verifies → notifies | Yes (on main) |
| **Deploy Test** | Same as Dev | Manual click |
| **Deploy Prod** | Same as Dev | Manual click |
| **Rollback** | Undo button per environment | Manual click (if needed) |

## Documentation

| Guide | For |
|---|---|
| [Platform Guide](docs/platform-guide.md) | Understanding the platform architecture |
| [New Project Checklist](docs/new-project-checklist.md) | Setting up a new database project |
| [Runbook](docs/runbook.md) | What to do when things break |
| [Security Controls](docs/security-controls.md) | Compliance and security details |
| [Getting Started](docs/getting-started.md) | GitLab setup guide |
| [Naming Conventions](docs/naming-conventions.md) | File naming rules |

## Security Controls

| Control | Implementation |
|---|---|
| **Credentials** | GitLab CI/CD protected + masked variables |
| **Service accounts** | Dedicated `deploy_svc` with least privilege |
| **Approval gates** | Manual approval for Test and Prod |
| **Audit logging** | Who/what/when/where in every job log |
| **Encrypted connections** | sqlcmd `-N` flag |
| **Post-deploy verification** | Health checks + custom verification query |
| **Notifications** | Success/failure alerts (pipeline log + optional webhook) |
| **Rollback** | Manual undo button per environment |
