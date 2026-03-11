# SQL Server Database Deployment Pipeline

Automates SQL Server database deployments using GitLab CI/CD. Built for DBAs learning DevOps.

## Repository Structure

```
.
├── .gitlab-ci.yml          # Pipeline definition — the "brain" of CI/CD
├── migrations/             # SQL scripts that change the database (forward)
│   └── V001__create_customers_table.sql
├── rollback/               # SQL scripts that undo migrations (backward)
│   └── R001__drop_customers_table.sql
├── scripts/                # Scripts that run the SQL (bash + PowerShell)
│   ├── test-sql-syntax.sh  # Lints SQL files (bash — used by pipeline)
│   ├── run-migration.sh    # Executes migrations (bash — used by pipeline)
│   ├── Test-SqlSyntax.ps1  # Lints SQL files (PowerShell — for Windows runners)
│   ├── Run-Migration.ps1   # Executes migrations (PowerShell — for Windows runners)
│   └── Run-Rollback.ps1    # Executes rollbacks (PowerShell — for Windows runners)
├── pipeline/
│   └── templates.yml       # Reusable pipeline job settings
├── docs/
│   ├── getting-started.md  # Setup guide for GitLab
│   └── naming-conventions.md
└── README.md
```

## How the Pipeline Works

When you push SQL changes, GitLab runs this pipeline automatically:

```
Push code → Lint/Check → Dry Run → Deploy Dev → Deploy Test (manual gate)
```

| Stage | What It Does | DBA Equivalent |
|---|---|---|
| **Lint** | Checks file naming, no USE statements, basic hygiene | Senior DBA reviewing your script |
| **Dry Run** | Parses SQL without executing (catches syntax errors) | Ctrl+F5 in SSMS (Parse) |
| **Deploy Dev** | Runs the migration on Dev | Running in your Dev SSMS window |
| **Deploy Test** | Runs on Test after manual approval | Change Advisory Board (CAB) review |

## Quick Start

### 1. Create a Migration

Create a new SQL file in `migrations/` following this naming convention:

```
V001__create_customers_table.sql
│││    │
││└── Three-digit version number (sequential, never reuse)
│└─── "V" for version (always uppercase)
│     Double underscore separator ──┘
└──── Description in lowercase_with_underscores
```

### 2. Create the Matching Rollback

For every migration, write a rollback in `rollback/`:

```
R001__drop_customers_table.sql
```

The version number (001) must match the migration it reverses.

### 3. Push and Watch

```bash
git add migrations/V001__create_customers_table.sql
git add rollback/R001__drop_customers_table.sql
git commit -m "Add V001 create customers table"
git push origin main
```

Go to **GitLab → CI/CD → Pipelines** to see it run.

### 4. Approve Test Deployment

If Dev succeeds, the Test stage shows as "blocked" (waiting for approval).
Click the **Play** button next to the Test job to deploy.

## DBA-to-DevOps Concept Map

| What You Know (DBA) | What It's Called (DevOps) |
|---|---|
| Run a script in SSMS | A pipeline **job** runs it |
| "Test this in Dev first" | Pipeline **stages** enforce the order |
| "Who ran this? When?" | Git **commit history** tracks everything |
| "Can we undo this?" | **Rollback scripts** paired with migrations |
| "Don't touch Prod without approval" | **Manual gates** block until approved |
| Copy-pasting the same SSMS settings | **Pipeline templates** (DRY principle) |
| Checking scripts before running | **Lint stage** catches mistakes automatically |

## Environment Variables

Set these in **GitLab → Settings → CI/CD → Variables**:

| Variable | Description | Example |
|---|---|---|
| `DEV_DB_SERVER` | Dev SQL Server hostname | `dev-sql01.internal` |
| `DEV_DB_NAME` | Dev database name | `AppDB_Dev` |
| `TEST_DB_SERVER` | Test SQL Server hostname | `test-sql01.internal` |
| `TEST_DB_NAME` | Test database name | `AppDB_Test` |
| `DB_USER` | SQL login username | `deploy_svc` |
| `DB_PASSWORD` | SQL login password (**mask this!**) | `********` |

> **Never store passwords in files.** Use GitLab CI/CD variables with the "Masked" and "Protected" options enabled.

## Manual Rollback

If a deployment fails and you need to undo it:

```powershell
# From a machine with sqlcmd access:
sqlcmd -S dev-sql01 -d AppDB_Dev -U deploy_svc -P <password> -i rollback/R001__drop_customers_table.sql
```

## Troubleshooting

| Problem | Likely Cause | Fix |
|---|---|---|
| Lint stage fails | File naming or USE statement | Check job output for specific error |
| Dry run fails | SQL syntax error or missing object | Review the SQL in SSMS Parse mode |
| Deploy fails | DB error (permissions, existing objects) | Check sqlcmd output in job log |
| Pipeline doesn't trigger | `.gitlab-ci.yml` syntax error | Validate at CI/CD → Editor in GitLab |

## Security Controls

This pipeline includes DevSecOps controls for regulated environments.
See [docs/security-controls.md](docs/security-controls.md) for full details.

| Control | Implementation |
|---|---|
| **Credentials** | GitLab CI/CD protected + masked variables (never in code) |
| **Service accounts** | Dedicated `deploy_svc` with least privilege |
| **Approval gates** | Manual approval required for Test and Prod |
| **Audit logging** | Pipeline logs capture who/what/when/where for every deployment |
| **Encrypted connections** | sqlcmd uses `-N` flag for encrypted connections |
| **Timeouts** | Login timeout (30s) and query timeout (5min) prevent hung jobs |
| **Rollback capability** | Every migration has a matching rollback script |

## Next Steps

Once you're comfortable with this setup:
1. Explore **Flyway** or **Liquibase** for migration tracking
2. Add **database unit tests** using tSQLt
3. Implement **schema comparison** with SQL Server Data Tools (SSDT)
4. Set up a **self-hosted Windows runner** for real SQL Server deployments
