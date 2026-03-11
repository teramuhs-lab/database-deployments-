# Resume Language Evolution: SQL DBA → Database DevOps / Platform Engineer

This document maps what you built to how you should describe it on your resume,
LinkedIn, and in interviews. Every claim below is backed by working code in your
two GitLab repositories.

---

## Your Two Portfolio Projects

| Repo | Role It Proves |
|---|---|
| `database-deployments` | Database DevOps Engineer / Platform Engineer |
| `data-pipeline-customers` | Data Engineer / Pipeline Developer |

---

## Language Translation: Before → After

### Identity

| Before (DBA Language) | After (DevOps/Platform Language) |
|---|---|
| SQL Server DBA | Database Reliability Engineer |
| I manage databases | I build automated database delivery platforms |
| I write SQL scripts | I design version-controlled database releases |
| I do patching and maintenance | I implement CI/CD pipelines for database change management |
| I support development teams | I enable self-service database deployments for engineering teams |

### Daily Work

| What You Did | Old Way to Say It | New Way to Say It |
|---|---|---|
| Created `pipeline/database-deploy.yml` | "I wrote a deployment script" | "Designed a reusable CI/CD platform template that standardizes database deployments across all projects" |
| Created `scripts/test-sql-syntax.sh` | "I check SQL before running it" | "Built automated SQL linting into the CI/CD pipeline to catch issues before they reach any environment" |
| Created manual approval gates | "I ask for permission before deploying" | "Implemented gated release workflows with manual approval for Test and Production environments" |
| Created rollback jobs | "I can undo changes" | "Designed one-click rollback capability per environment with audit logging" |
| Created `scripts/verify-deployment.sh` | "I check if the deploy worked" | "Built post-deployment health checks including connectivity, database state, and custom verification queries" |
| Created `scripts/notify.sh` | "I tell people what happened" | "Integrated deployment notifications via webhook (Slack/Teams compatible) with structured status reporting" |
| Created `docs/security-controls.md` | "I follow security rules" | "Documented DevSecOps controls aligned with STIG, SOX, HIPAA, and PCI-DSS compliance frameworks" |
| Created `docs/runbook.md` | "I know how to fix things" | "Authored operational runbooks covering 10 incident response procedures including rollback decision flowcharts" |
| Created the platform template pattern | "I made it reusable" | "Architected a platform engineering model where project teams configure 3 variables and inherit a full deployment pipeline" |
| Created `extract_data.py` | "I pull data from databases" | "Built data extraction layer supporting CSV and SQL Server sources via pyodbc with encrypted connections" |
| Created `transform_data.py` | "I clean up data" | "Implemented data transformation pipeline with 7 standardized cleaning rules and non-destructive quality flagging" |
| Created `validate_data.py` | "I check the data" | "Designed a 5-gate data quality validation framework with configurable acceptance thresholds" |
| Created `data-pipeline.yml` | "I scheduled an ETL job" | "Orchestrated a 4-stage data pipeline (extract → transform → validate → report) via GitLab CI/CD" |

---

## Skill Categories for Your Resume

### CI/CD & Pipeline Engineering
**What you built:** GitLab CI/CD pipelines with 5+ stages, hidden job templates, manual approval gates, retry logic, and environment-based deployments.

**Resume bullets:**
- Designed and implemented multi-stage GitLab CI/CD pipelines for automated SQL Server database deployments across Dev, Test, and Production environments
- Built reusable pipeline templates using GitLab `extends` and `include` patterns, reducing per-project pipeline configuration to 3 variables
- Implemented gated release workflows with manual approval for production deployments and one-click rollback capability

### Platform Engineering
**What you built:** A reusable deployment platform that any database project can adopt by including one template file.

**Resume bullets:**
- Architected a database deployment platform separating platform logic (shared templates, scripts) from project configuration (migration files, variables)
- Created standardized deployment toolkit (lint, dry-run, deploy, verify, notify, rollback) consumed by multiple database projects
- Designed self-service onboarding process enabling new database projects to adopt CI/CD in under 30 minutes

### DevSecOps & Compliance
**What you built:** Security controls, audit logging, encrypted connections, service accounts with least privilege, protected variables.

**Resume bullets:**
- Implemented DevSecOps controls including encrypted database connections, masked credentials, and service accounts with least-privilege roles (db_ddladmin + db_datareader)
- Designed audit trail capturing who/what/when/where for every deployment action across Git history, pipeline logs, and optional SQL Server Audit
- Documented compliance alignment with STIG, SOX, HIPAA, and PCI-DSS frameworks for database deployment workflows

### Data Engineering
**What you built:** Python ETL pipeline with extraction, transformation, validation, and orchestration.

**Resume bullets:**
- Built Python ETL pipeline extracting data from CSV and SQL Server sources, applying 7 transformation rules, and validating through 5 quality gates
- Designed data quality framework with non-destructive flagging, configurable acceptance thresholds, and detailed quality reports
- Orchestrated end-to-end data pipeline via GitLab CI/CD with artifact passing between stages and failure-aware execution

### Infrastructure & Scripting
**What you built:** Bash scripts, PowerShell scripts, Python scripts — all integrated into CI/CD.

**Resume bullets:**
- Developed cross-platform deployment scripts in Bash and PowerShell for SQL Server migration execution, rollback, and verification
- Built SQL linting automation checking naming conventions, prohibited patterns, idempotency, and rollback file existence
- Implemented Python-based data pipeline orchestrator with subprocess management, exit code propagation, and structured logging

---

## Technical Skills Section

```
CI/CD:           GitLab CI/CD, YAML pipelines, multi-stage deployments, gated releases
Database:        SQL Server, sqlcmd, T-SQL, DDL/DML, migrations, rollback patterns
Scripting:       Python, Bash, PowerShell
Data:            ETL pipelines, data quality validation, CSV/SQL extraction, pyodbc
Security:        DevSecOps, STIG controls, encrypted connections, least-privilege access
Platform:        Template-based architecture, self-service tooling, operational runbooks
Tools:           Git, GitLab, VS Code
Compliance:      SOX, HIPAA, PCI-DSS awareness
```

---

## LinkedIn Headline Progression

| Stage | Headline |
|---|---|
| Where you started | SQL Server DBA |
| After Month 1-2 | SQL Server DBA · Building CI/CD Pipelines for Database Deployments |
| After Month 3-4 | Database DevOps Engineer · Automating SQL Server Delivery with GitLab CI/CD |
| After Month 5 | Database Platform Engineer · CI/CD, DevSecOps, Data Pipelines |
| Target role | Platform Engineer · Database Reliability · Data Pipeline Orchestration |

---

## LinkedIn Summary (Ready to Use)

```
Database professional transitioning from traditional DBA operations into
Database DevOps and Platform Engineering.

I build automated, secure, and auditable database deployment pipelines
using GitLab CI/CD, Python, and Bash. My approach brings platform
engineering principles to database operations — reusable templates,
self-service tooling, and compliance-aligned security controls.

Recent work:
→ Database deployment platform with lint, dry-run, multi-environment
  deploy, verification, notifications, and rollback (GitLab CI/CD)
→ Data quality pipeline: Python ETL with extraction, transformation,
  5-gate validation, and CI/CD orchestration
→ DevSecOps controls aligned with STIG, SOX, HIPAA, PCI-DSS

Core skills: GitLab CI/CD · SQL Server · Python · Bash · PowerShell ·
Platform Engineering · DevSecOps · Data Pipelines

Open to: Database DevOps Engineer, Platform Engineer, Database Reliability
Engineer, Data Engineer roles
```

---

## Interview Talking Points

### "Tell me about a project you've built recently."

> "I built a database deployment platform using GitLab CI/CD. The problem was
> that every database project had its own deployment process — copy-paste scripts,
> inconsistent security, no rollback capability. I designed a reusable pipeline
> template where project teams set 3 variables and inherit a full deployment
> workflow: automated linting, dry-run parsing, multi-environment deployment with
> manual approval gates, post-deployment health checks, webhook notifications, and
> one-click rollback. Security controls include encrypted connections, masked
> credentials, least-privilege service accounts, and audit trails aligned with
> STIG and SOX frameworks."

### "What's your experience with data pipelines?"

> "I built a Python ETL pipeline that extracts data from CSV or SQL Server,
> applies 7 transformation rules to clean quality issues, then validates through
> 5 quality gates — row counts, schema checks, duplicate detection, threshold-based
> acceptance, and critical issue detection. The pipeline is orchestrated through
> GitLab CI/CD with 4 stages, where artifacts pass between stages and any failure
> stops the pipeline. I designed it with non-destructive flagging — bad data gets
> flagged for review rather than silently dropped."

### "How do you handle security in your deployments?"

> "I implemented defense in depth. Credentials are stored as GitLab protected and
> masked variables — never in code. Service accounts use least-privilege roles,
> only db_ddladmin and db_datareader. Database connections are encrypted via sqlcmd's
> -N flag. Production deployments require manual approval, creating a separation of
> duties. Every action is audit-logged with who, what, when, and where — through Git
> history, pipeline logs, and optionally SQL Server Audit. The controls map to
> specific STIG findings and align with SOX, HIPAA, and PCI-DSS requirements."

### "What does platform engineering mean to you?"

> "It means building once and scaling to many. Instead of 10 database projects with
> 10 different deployment processes, I built one reusable template. Each project
> includes the template and sets 3 variables — that's it. Fix a bug in the template,
> every project gets the fix. Add a feature, every project inherits it. The platform
> team maintains the template and scripts, project teams maintain their SQL migrations.
> It's the same principle as a standardized SQL Agent job template, but applied to
> the entire deployment lifecycle."

---

## What Each File Proves

| File | Skill It Demonstrates |
|---|---|
| `.gitlab-ci.yml` | CI/CD configuration, template consumption |
| `pipeline/database-deploy.yml` | Pipeline design, job templates, DRY principle |
| `scripts/test-sql-syntax.sh` | Bash scripting, automated quality gates |
| `scripts/run-migration.sh` | Database automation, sqlcmd, security flags |
| `scripts/run-rollback.sh` | Rollback design, error handling |
| `scripts/verify-deployment.sh` | Post-deployment validation, health checks |
| `scripts/notify.sh` | Webhook integration, structured reporting |
| `scripts/Test-SqlSyntax.ps1` | PowerShell scripting, cross-platform support |
| `scripts/Run-Migration.ps1` | PowerShell database automation |
| `migrations/V001__*.sql` | Idempotent SQL, migration patterns |
| `rollback/R001__*.sql` | Rollback strategy, safe DDL |
| `docs/security-controls.md` | DevSecOps knowledge, compliance awareness |
| `docs/runbook.md` | Operational maturity, incident response |
| `docs/platform-guide.md` | Platform engineering concepts, documentation |
| `extract/extract_data.py` | Python, data extraction, pyodbc |
| `transform/transform_data.py` | Data transformation, quality flagging |
| `validate/validate_data.py` | Data validation, quality frameworks |
| `run_pipeline.py` | Pipeline orchestration, subprocess management |
| `data-pipeline.yml` / `.gitlab-ci.yml` (pipeline repo) | CI/CD for data pipelines |

---

## Key Numbers for Your Resume

| Metric | Value |
|---|---|
| Pipeline stages designed | 9 (lint, dry-run, deploy x3, extract, transform, validate, report) |
| Environments managed | 3 (Dev, Test, Prod) |
| Automated quality checks | 11 (6 SQL lint + 5 data validation) |
| Security controls documented | 7 categories (credentials, service accounts, approval gates, audit, encryption, STIG, compliance) |
| Scripts maintained | 8 (3 bash + 3 PowerShell + 3 Python) |
| Data transformations | 7 rules applied per row |
| Compliance frameworks aligned | 4 (STIG, SOX, HIPAA, PCI-DSS) |
| Operational procedures documented | 10 runbook sections |
| Repos delivering independent pipelines | 2 |
