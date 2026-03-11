# DevSecOps Security Controls

This document defines the security controls for the SQL Server deployment pipeline.
Written for DBAs working in regulated environments (STIG, SOX, HIPAA, PCI-DSS).

## 1. Protected GitLab Variables

All database credentials are stored in **GitLab CI/CD Variables**, never in code.

### How to set them up

Go to: **Settings > CI/CD > Variables > Add variable**

| Variable | Example Value | Protected | Masked | Why |
|---|---|---|---|---|
| `DEV_DB_SERVER` | `dev-sql01.internal` | No | No | Non-sensitive, but keeps config out of code |
| `DEV_DB_NAME` | `AppDB_Dev` | No | No | Same |
| `TEST_DB_SERVER` | `test-sql01.internal` | Yes | No | Protected = only available on protected branches |
| `TEST_DB_NAME` | `AppDB_Test` | Yes | No | Same |
| `PROD_DB_SERVER` | `prod-sql01.internal` | Yes | No | Only `main` branch can access this |
| `PROD_DB_NAME` | `AppDB_Prod` | Yes | No | Same |
| `DB_USER` | `deploy_svc` | Yes | No | Service account username |
| `DB_PASSWORD` | `(your password)` | Yes | **Yes** | Masked = hidden in job logs |

### What "Protected" means

- Only jobs running on **protected branches** (like `main`) can access these variables
- Feature branches can't see prod credentials — even if someone tries
- Go to **Settings > Repository > Protected branches** to mark `main` as protected

### What "Masked" means

- The variable value is hidden in pipeline job logs
- If a script accidentally prints the password, GitLab replaces it with `[MASKED]`
- Always mask `DB_PASSWORD` and any tokens

### Rules

- NEVER store credentials in `.gitlab-ci.yml`, scripts, or any file in the repo
- NEVER echo/print credential variables in scripts
- Rotate `DB_PASSWORD` on a schedule (90 days recommended)
- Review who has access to CI/CD settings regularly

## 2. Service Account Guidance

### Create a dedicated service account

Do NOT use your personal DBA account for pipeline deployments.

**SQL Server setup:**

```sql
-- Create a dedicated login for pipeline deployments
CREATE LOGIN [deploy_svc] WITH PASSWORD = 'UseAStrongPasswordHere!';

-- Create user in each target database
USE [AppDB_Dev];
CREATE USER [deploy_svc] FOR LOGIN [deploy_svc];

-- Grant ONLY what's needed (principle of least privilege)
-- For DDL deployments (CREATE TABLE, ALTER TABLE, etc.):
ALTER ROLE [db_ddladmin] ADD MEMBER [deploy_svc];

-- For reading schema info:
ALTER ROLE [db_datareader] ADD MEMBER [deploy_svc];

-- Do NOT grant these unless absolutely necessary:
-- db_owner        ← too much power
-- sysadmin        ← never for a service account
-- db_datawriter   ← only if migrations INSERT seed data
```

### Service account rules

| Rule | Why |
|---|---|
| One account per environment | Dev deploy_svc can't touch Prod |
| No interactive login | Service accounts should be denied SSMS access |
| Password rotation every 90 days | Compliance requirement |
| No `sysadmin` role | Principle of least privilege |
| Audit login activity | Track who/what used the account |

### Per-environment accounts (recommended for production)

| Environment | Account | Permissions |
|---|---|---|
| Dev | `deploy_svc_dev` | `db_ddladmin`, `db_datareader` |
| Test | `deploy_svc_test` | `db_ddladmin`, `db_datareader` |
| Prod | `deploy_svc_prod` | `db_ddladmin`, `db_datareader` (or more restrictive) |

## 3. Approval Gates

The pipeline enforces a promotion path with manual gates:

```
Lint (auto) → Dry Run (auto) → Dev (auto) → Test (MANUAL) → Prod (MANUAL)
```

### What this means

- **No one can skip straight to Prod** — the pipeline enforces the order
- **Test and Prod require a human click** — no accidental deployments
- **Git history tracks who clicked** — audit trail built in

### GitLab environment protection (additional security)

For stricter control on Prod, go to: **Settings > CI/CD > Protected environments**

- Add `prod` as a protected environment
- Set **Allowed to deploy** to specific users or groups
- This means only authorized people can click the Prod deploy button

## 4. Audit Logging

### What's already tracked by Git + GitLab

| Event | Where to find it |
|---|---|
| Who changed what SQL | `git log` — every commit has author + timestamp |
| Who approved a deployment | Pipeline job log — shows who clicked "Play" |
| What ran on which database | Job log output — scripts print server/db/timestamp |
| Deployment success/failure | Pipeline status — green/red per stage |
| Environment deploy history | GitLab > Deployments > Environments |

### Pipeline audit output

Every deploy and rollback script prints an audit header:

```
============================================
SQL Server Migration Runner
============================================
Server:     prod-sql01.internal
Database:   AppDB_Prod
Username:   deploy_svc
Script:     migrations/V001__create_customers_table.sql
Mode:       EXECUTE
Timestamp:  2026-03-11 14:30:00
============================================
```

This is captured in the GitLab job log and retained based on your GitLab plan's log retention policy.

### SQL Server audit (recommended addition)

Enable SQL Server Audit on your target databases:

```sql
-- Create a server audit
CREATE SERVER AUDIT [DeploymentAudit]
TO FILE (FILEPATH = 'C:\SQLAudit\', MAXSIZE = 100 MB);
ALTER SERVER AUDIT [DeploymentAudit] WITH (STATE = ON);

-- Create an audit specification for DDL changes
CREATE DATABASE AUDIT SPECIFICATION [DeploymentChanges]
FOR SERVER AUDIT [DeploymentAudit]
ADD (SCHEMA_OBJECT_CHANGE_GROUP),
ADD (DATABASE_OBJECT_CHANGE_GROUP)
WITH (STATE = ON);
```

This captures every `CREATE`, `ALTER`, `DROP` on the database — even if someone bypasses the pipeline.

## 5. Secure Connection Handling

### Use encrypted connections

In production, always use encrypted connections to SQL Server:

```bash
# In run-migration.sh, add -N (encrypt) and -C (trust server certificate)
sqlcmd -S $SERVER -d $DATABASE -U $USERNAME -P $PASSWORD -i $SCRIPT_PATH -b -N
```

```powershell
# In Run-Migration.ps1, add to sqlcmd args:
$sqlcmdArgs += "-N"  # Encrypt connection
```

### Connection security checklist

| Control | How |
|---|---|
| Encrypted connections | Use `-N` flag with sqlcmd |
| No hardcoded credentials | CI/CD variables only |
| No credentials in logs | Mask variables + never echo passwords |
| Connection timeout | Add `-l 30` (30-second login timeout) |
| Query timeout | Add `-t 300` (5-minute query timeout) |
| No persistent connections | Pipeline containers are destroyed after each job |

### Network security

- Pipeline runners should connect to SQL Server via **private network** (not public internet)
- Use a self-hosted runner inside your network for production deployments
- Shared GitLab runners should only be used for lint/dry-run (no real DB access)

## 6. STIG-Aware Practices

STIG = Security Technical Implementation Guide (DoD standard, widely adopted).

### How this pipeline aligns with common STIG requirements

| STIG Control | How We Address It |
|---|---|
| **V-213932** — Audit DDL changes | SQL Server Audit + pipeline job logs |
| **V-213934** — Limit DBA account usage | Dedicated service account, not personal accounts |
| **V-213947** — Encrypt connections | Use `-N` flag for encrypted sqlcmd connections |
| **V-213950** — Separate duties | Different service accounts per environment |
| **V-213961** — Track schema changes | Git history + versioned migration scripts |
| **V-213969** — Approve changes before Prod | Manual approval gates (when: manual) |
| **V-214001** — Remove unnecessary permissions | Service account has minimal roles |

### Additional STIG recommendations

1. **Disable `xp_cmdshell`** on all SQL Servers — never enable it for deployments
2. **Disable `CLR integration`** unless explicitly needed
3. **Set password policy** on service accounts (enforce complexity + expiration)
4. **Log failed login attempts** — SQL Server does this by default, verify it's on
5. **Review permissions quarterly** — document who has access and why

## 7. Compliance Quick Reference

### For SOX compliance (financial systems)

- All production changes must be approved (manual gate handles this)
- Separation of duties: developers can't deploy to prod without approval
- Full audit trail of changes (git log + pipeline logs)
- Rollback capability for every change (rollback scripts)

### For HIPAA compliance (healthcare systems)

- Encrypted connections to databases containing PHI
- Access logging for all database interactions
- Minimum necessary access (least privilege service accounts)
- Change management documentation (this file + git history)

### For PCI-DSS compliance (payment systems)

- No production credentials in code (CI/CD variables)
- Network segmentation (self-hosted runner in cardholder data environment)
- Change control process (manual gates + approval)
- Logging and monitoring (pipeline logs + SQL Server audit)
