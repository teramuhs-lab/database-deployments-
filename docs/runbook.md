# Operational Runbook

Step-by-step procedures for common pipeline operations.
Use this when things go wrong or when performing routine tasks.

## Table of Contents

1. [Normal Deployment](#1-normal-deployment)
2. [Failed Lint Stage](#2-failed-lint-stage)
3. [Failed Dry Run](#3-failed-dry-run)
4. [Failed Deployment](#4-failed-deployment)
5. [Emergency Rollback](#5-emergency-rollback)
6. [Pipeline Won't Trigger](#6-pipeline-wont-trigger)
7. [Stuck or Hung Job](#7-stuck-or-hung-job)
8. [Rollback Decision Guide](#8-rollback-decision-guide)
9. [Adding a New Migration](#9-adding-a-new-migration)
10. [Rotating Service Account Password](#10-rotating-service-account-password)

---

## 1. Normal Deployment

**When:** You have a new SQL change to deploy.

**Steps:**

1. Create migration file: `migrations/V###__description.sql`
2. Create matching rollback: `rollback/R###__description.sql`
3. Commit and push:
   ```bash
   git add migrations/V###__*.sql rollback/R###__*.sql
   git commit -m "Add V### description"
   git push
   ```
4. Watch pipeline: **Build > Pipelines** in GitLab
5. Verify lint and dry-run pass (automatic)
6. Verify deploy-to-dev passes (automatic on main)
7. Click **Play** on deploy-to-test after verifying Dev
8. Click **Play** on deploy-to-prod after verifying Test
9. Check verification results in the job log

**Expected result:** All stages green.

---

## 2. Failed Lint Stage

**Symptoms:** Pipeline stops at lint stage with red X.

**Steps:**

1. Click on the **lint-sql** job to see the log
2. Look for lines starting with `FAIL:`
3. Common failures and fixes:

| Error | Cause | Fix |
|---|---|---|
| File name doesn't match convention | Wrong naming pattern | Rename to `V###__description.sql` (lowercase, underscores) |
| Found USE statement | `USE [DatabaseName]` in script | Remove the USE statement — pipeline controls the target DB |
| File is empty | Accidentally committed empty file | Add your SQL to the file |
| No matching rollback file | Missing `R###__*.sql` in rollback/ | Create the rollback file |

4. Fix the issue, commit, push — pipeline re-runs automatically

---

## 3. Failed Dry Run

**Symptoms:** Lint passes but dry-run fails.

**Steps:**

1. Click on **dry-run-migration** job to see the log
2. Check the sqlcmd output section
3. Common failures:

| Error | Cause | Fix |
|---|---|---|
| Invalid object name | Table/column doesn't exist | Check your SQL references |
| Incorrect syntax | SQL syntax error | Test in SSMS Parse mode (Ctrl+F5) |
| Login failed | Wrong credentials | Check CI/CD variables in Settings |
| Connection timeout | Server unreachable | Verify server name and network access |

4. Fix the SQL, commit, push

---

## 4. Failed Deployment

**Symptoms:** Deploy-to-dev, deploy-to-test, or deploy-to-prod fails.

**Severity by environment:**

| Environment | Severity | Action |
|---|---|---|
| Dev | Low | Fix and redeploy — Dev is for breaking things |
| Test | Medium | Investigate, rollback if needed, fix and redeploy |
| Prod | **HIGH** | Stop. Assess impact. Follow rollback decision guide (Section 8) |

**Steps:**

1. Click on the failed deploy job to see the log
2. Find the `--- sqlcmd output ---` section
3. Check the error message
4. If the migration partially applied:
   - Check what objects were created/modified
   - Decide whether to rollback or fix-forward
5. If rollback is needed, click **Play** on the rollback job for that environment
6. Document what happened in a git commit message

---

## 5. Emergency Rollback

**When:** A deployment went wrong and you need to undo it immediately.

**Steps:**

1. Go to **Build > Pipelines** in GitLab
2. Find the pipeline that deployed the bad change
3. Click **Play** on the rollback job for the affected environment:
   - `rollback-dev` for Dev
   - `rollback-test` for Test
   - `rollback-prod` for Prod
4. Watch the job log to confirm rollback succeeded
5. Verify the database is back to its previous state
6. Create a git commit documenting the rollback and why

**Important:** Rollback scripts only undo structural changes (DROP TABLE, DROP COLUMN).
If the migration inserted or modified DATA, the rollback script must handle that too.

---

## 6. Pipeline Won't Trigger

**Symptoms:** You pushed code but no pipeline appears.

**Checklist:**

| Check | How |
|---|---|
| Did the push succeed? | Run `git log --oneline -1` — does it match GitLab? |
| Is `.gitlab-ci.yml` valid? | Go to **Build > Pipeline editor** — check for errors |
| Are shared runners enabled? | Go to **Settings > CI/CD > Runners** |
| Is the branch correct? | Deploy jobs only run on `main` |
| Is there a YAML syntax error? | Check the Pipeline editor for red warnings |

---

## 7. Stuck or Hung Job

**Symptoms:** Job shows "running" for longer than expected (> 10 minutes for a migration).

**Steps:**

1. Click on the running job
2. Check the last output line — is it waiting for something?
3. If hung on sqlcmd: the query timeout (-t 300) should eventually kill it
4. If still stuck after 5+ minutes, click **Cancel** on the job
5. Check if the migration partially applied on the database
6. Fix the root cause (usually network or lock contention)
7. Re-run or rollback as needed

**Common causes:**

| Cause | Fix |
|---|---|
| Table lock contention | Run during low-traffic window |
| Large table ALTER | Test on Dev first to estimate time |
| Network issue | Check runner connectivity to SQL Server |
| Runner out of resources | Check GitLab runner status |

---

## 8. Rollback Decision Guide

**When a deployment fails, use this flowchart:**

```
Did the migration script start executing?
├── NO → Safe. Fix the script and redeploy.
└── YES
    ├── Did it complete fully?
    │   ├── YES → Change is applied. Test it. If bad, rollback.
    │   └── NO (partial)
    │       ├── Is the database in a usable state?
    │       │   ├── YES → May be able to fix-forward (apply remaining changes)
    │       │   └── NO → ROLLBACK IMMEDIATELY
    │       └── Were data changes made (INSERT/UPDATE/DELETE)?
    │           ├── YES → Rollback needs to handle data too. Check rollback script.
    │           └── NO (DDL only) → Standard rollback should work.
    └── Is this Prod?
        ├── YES → Notify team lead. Rollback. Post-incident review.
        └── NO → Rollback, fix, redeploy.
```

**Rule of thumb:**
- **DDL changes** (CREATE, ALTER, DROP) → Rollback is usually safe
- **Data changes** (INSERT, UPDATE, DELETE) → Rollback needs careful review
- **Mixed changes** → Test the rollback on Dev/Test first

---

## 9. Adding a New Migration

**Step-by-step:**

1. Check the latest version number:
   ```bash
   ls migrations/
   # If V001 exists, your next file is V002
   ```

2. Create the migration file:
   ```bash
   # Use the naming convention: V###__description.sql
   touch migrations/V002__add_email_to_customers.sql
   ```

3. Write your SQL (no USE statements, end with GO):
   ```sql
   ALTER TABLE dbo.Customers
   ADD Email NVARCHAR(255) NULL;
   GO
   ```

4. Create the matching rollback:
   ```bash
   touch rollback/R002__remove_email_from_customers.sql
   ```

5. Write the rollback SQL:
   ```sql
   ALTER TABLE dbo.Customers
   DROP COLUMN Email;
   GO
   ```

6. Update the pipeline variable (in `.gitlab-ci.yml`):
   ```yaml
   variables:
     MIGRATION_FILE: "migrations/V002__add_email_to_customers.sql"
     ROLLBACK_FILE: "rollback/R002__remove_email_from_customers.sql"
   ```

7. Commit and push:
   ```bash
   git add migrations/ rollback/ .gitlab-ci.yml
   git commit -m "Add V002 add email column to customers"
   git push
   ```

---

## 10. Rotating Service Account Password

**When:** Every 90 days or after a security incident.

**Steps:**

1. Change the password in SQL Server:
   ```sql
   ALTER LOGIN [deploy_svc] WITH PASSWORD = 'NewStrongPassword!';
   ```

2. Update the GitLab CI/CD variable:
   - Go to **Settings > CI/CD > Variables**
   - Find `DB_PASSWORD`
   - Click edit, paste new password
   - Ensure **Protected** and **Masked** are checked
   - Save

3. Test by re-running a pipeline (click retry on a recent one)

4. Document the rotation date

**Important:** Do steps 1 and 2 together. If you change SQL Server first but forget GitLab, all deployments will fail with "Login failed."
