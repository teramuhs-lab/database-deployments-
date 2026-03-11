# Database Platform Engineering Guide

This guide explains how to use the database deployment platform.
It's designed for DBAs and engineers who want to deploy SQL changes
using the standardized pipeline.

## What is Platform Engineering?

**Before platform engineering:**
- Every database project has its own pipeline, scripts, and process
- Copy-paste from one project to another
- Fix a bug in one project → forget to fix it in the other 9
- New team member → "read this 50-page wiki and good luck"

**After platform engineering:**
- One reusable template defines the deployment process
- Every project includes the template and sets 3 variables
- Fix a bug in the template → every project gets the fix
- New team member → "include the template and add your SQL"

### DBA Analogy

| Before | After |
|---|---|
| Copy-paste SQL Agent jobs per database | One job template, applied everywhere |
| 10 databases = 10 different processes | 10 databases = 1 platform |
| Each DBA has their own scripts | One standard toolkit |
| "How does Project X deploy?" | "Same way as everything else" |

## Architecture

```
pipeline/database-deploy.yml    ← PLATFORM (reusable template)
    Defines: stages, jobs, verification, notifications, rollback
    Maintained by: Platform team (you)
    Changed: Rarely (only to improve the platform)

.gitlab-ci.yml                  ← PROJECT (per-database config)
    Defines: which migration, which rollback, which verification
    Maintained by: Each project team
    Changed: Every deployment

scripts/*.sh                    ← TOOLS (reusable scripts)
    The actual execution logic
    Maintained by: Platform team
    Changed: When adding features or fixing bugs

docs/                           ← DOCUMENTATION
    How to use the platform
    Maintained by: Platform team
    Changed: When platform changes
```

## How to Use the Platform

### For a New Database Project

1. Create a new GitLab repo
2. Copy this folder structure:
   ```
   your-new-project/
   ├── .gitlab-ci.yml          ← 10 lines (include template + variables)
   ├── migrations/             ← Your SQL scripts go here
   ├── rollback/               ← Your rollback scripts go here
   ├── scripts/                ← Copy from platform toolkit
   ├── pipeline/
   │   └── database-deploy.yml ← Copy from platform toolkit
   └── docs/                   ← Copy from platform toolkit
   ```

3. Edit `.gitlab-ci.yml` with your project values:
   ```yaml
   include:
     - local: 'pipeline/database-deploy.yml'

   variables:
     MIGRATION_FILE: "migrations/V001__your_change.sql"
     ROLLBACK_FILE: "rollback/R001__undo_your_change.sql"
     VERIFY_QUERY: "SELECT COUNT(*) FROM sys.tables WHERE name='YourTable'"
   ```

4. Set CI/CD variables in GitLab UI (Settings > CI/CD > Variables)
5. Push and the pipeline runs

### For an Existing Project (Adding a New Migration)

1. Create your migration: `migrations/V002__add_column.sql`
2. Create the rollback: `rollback/R002__drop_column.sql`
3. Update `.gitlab-ci.yml`:
   ```yaml
   variables:
     MIGRATION_FILE: "migrations/V002__add_column.sql"
     ROLLBACK_FILE: "rollback/R002__drop_column.sql"
     VERIFY_QUERY: "SELECT COUNT(*) FROM sys.columns WHERE name='NewColumn'"
   ```
4. Push → pipeline runs automatically

## Standard Variable Naming

Every project using the platform must use these variable names.
This consistency makes it easy to move between projects.

### In `.gitlab-ci.yml` (project-specific)

| Variable | Purpose | Example |
|---|---|---|
| `MIGRATION_FILE` | Path to the SQL migration script | `migrations/V001__create_table.sql` |
| `ROLLBACK_FILE` | Path to the matching rollback script | `rollback/R001__drop_table.sql` |
| `VERIFY_QUERY` | SQL query to confirm the change worked | `SELECT COUNT(*) FROM sys.tables WHERE name='Customers'` |

### In GitLab CI/CD Settings (per-project secrets)

| Variable | Purpose | Protected | Masked |
|---|---|---|---|
| `DEV_DB_SERVER` | Dev SQL Server hostname | No | No |
| `DEV_DB_NAME` | Dev database name | No | No |
| `TEST_DB_SERVER` | Test SQL Server hostname | Yes | No |
| `TEST_DB_NAME` | Test database name | Yes | No |
| `PROD_DB_SERVER` | Prod SQL Server hostname | Yes | No |
| `PROD_DB_NAME` | Prod database name | Yes | No |
| `DB_USER` | Service account username | Yes | No |
| `DB_PASSWORD` | Service account password | Yes | **Yes** |
| `WEBHOOK_URL` | Slack/Teams notification URL (optional) | No | No |

### Naming Rules

1. **Environment prefix** for server/database: `DEV_`, `TEST_`, `PROD_`
2. **DB_ prefix** for credentials: `DB_USER`, `DB_PASSWORD`
3. **_FILE suffix** for file paths: `MIGRATION_FILE`, `ROLLBACK_FILE`
4. **_QUERY suffix** for SQL queries: `VERIFY_QUERY`
5. **ALL_CAPS_SNAKE_CASE** for all variable names

## File Naming Conventions

### Migration files

```
V###__description.sql
│││    │
││└── Three-digit version (001, 002, 003...)
│└─── "V" for version
│     Double underscore ──┘
└──── Description in lowercase_with_underscores
```

### Rollback files

```
R###__description.sql
│││    │
││└── Must match the migration version number
│└─── "R" for rollback
│     Double underscore ──┘
└──── Description of what it undoes
```

### Examples

| Migration | Rollback |
|---|---|
| `V001__create_customers_table.sql` | `R001__drop_customers_table.sql` |
| `V002__add_email_column.sql` | `R002__remove_email_column.sql` |
| `V003__create_orders_index.sql` | `R003__drop_orders_index.sql` |

## Platform Components

### What the template provides (you get this for free)

| Feature | What it does |
|---|---|
| **Lint** | Checks file naming, no USE statements, rollback exists |
| **Dry Run** | Parses SQL without executing |
| **Deploy** | Runs migration via sqlcmd |
| **Verify** | Checks connectivity + runs verification query |
| **Notify** | Prints deployment summary + optional webhook |
| **Rollback** | Manual undo button per environment |
| **Audit trail** | Logs who/what/when/where for every action |
| **Error handling** | Timeouts, retry on infra failures, failure notifications |
| **Encrypted connections** | sqlcmd uses -N flag |

### What you provide (per project)

| Your responsibility | How |
|---|---|
| SQL migration scripts | Write them in `migrations/` |
| Rollback scripts | Write them in `rollback/` |
| Verification query | Set `VERIFY_QUERY` in `.gitlab-ci.yml` |
| CI/CD variables | Set in GitLab UI per project |

## Onboarding a New Engineer

### Day 1 checklist

1. Read this document
2. Read [docs/runbook.md](runbook.md) — especially Section 9 (Adding a Migration)
3. Read [docs/security-controls.md](security-controls.md) — understand credential handling
4. Look at the existing migrations in `migrations/` for examples
5. Create a test migration on a Dev branch and watch the pipeline

### Key concepts to understand

| Concept | Where to learn |
|---|---|
| How the pipeline works | [docs/getting-started.md](getting-started.md) |
| File naming rules | [docs/naming-conventions.md](naming-conventions.md) |
| Security controls | [docs/security-controls.md](security-controls.md) |
| What to do when things break | [docs/runbook.md](runbook.md) |
| Platform architecture | This document |

## Future: Shared Toolkit Repo

Currently, all platform files live in each project repo. The next evolution is
a **shared toolkit repo** that projects pull from remotely:

```yaml
# Future: include from a shared repo instead of local files
include:
  - project: 'teramuhs-lab/db-platform-toolkit'
    file: 'pipeline/database-deploy.yml'
    ref: 'v1.0'   # Pin to a version for stability
```

This means:
- Fix a bug once → every project gets the fix on next pipeline run
- Version the toolkit (`v1.0`, `v1.1`) so projects can upgrade at their own pace
- Platform team maintains one repo, project teams just consume it
