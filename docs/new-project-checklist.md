# New Database Project Checklist

Use this checklist when setting up a new database for CI/CD deployment.

## Step 1: Create GitLab Project

- [ ] Create new project in GitLab (Private, no README)
- [ ] Clone locally: `git clone https://gitlab.com/your-group/your-project.git`

## Step 2: Copy Platform Files

Copy these from the platform toolkit into your new project:

```bash
# Copy platform files
cp -r platform/ your-project/pipeline/
cp -r scripts/ your-project/scripts/
cp -r docs/ your-project/docs/
cp .gitignore your-project/

# Create project-specific folders
mkdir your-project/migrations
mkdir your-project/rollback
```

## Step 3: Create .gitlab-ci.yml

Create this file in your project root:

```yaml
include:
  - local: 'pipeline/database-deploy.yml'

variables:
  MIGRATION_FILE: "migrations/V001__your_first_change.sql"
  ROLLBACK_FILE: "rollback/R001__undo_first_change.sql"
  VERIFY_QUERY: "SELECT COUNT(*) FROM INFORMATION_SCHEMA.TABLES WHERE TABLE_NAME='YourTable'"
```

## Step 4: Set GitLab CI/CD Variables

Go to: Settings > CI/CD > Variables

- [ ] `DEV_DB_SERVER` = your Dev SQL Server hostname
- [ ] `DEV_DB_NAME` = your Dev database name
- [ ] `TEST_DB_SERVER` = your Test SQL Server hostname (Protected)
- [ ] `TEST_DB_NAME` = your Test database name (Protected)
- [ ] `PROD_DB_SERVER` = your Prod SQL Server hostname (Protected)
- [ ] `PROD_DB_NAME` = your Prod database name (Protected)
- [ ] `DB_USER` = service account username (Protected)
- [ ] `DB_PASSWORD` = service account password (Protected + Masked)
- [ ] `WEBHOOK_URL` = Slack/Teams webhook (optional)

## Step 5: Create Service Account (if new)

Run on each SQL Server:

```sql
CREATE LOGIN [deploy_svc_projectname] WITH PASSWORD = 'StrongPassword!';
USE [YourDatabase];
CREATE USER [deploy_svc_projectname] FOR LOGIN [deploy_svc_projectname];
ALTER ROLE [db_ddladmin] ADD MEMBER [deploy_svc_projectname];
ALTER ROLE [db_datareader] ADD MEMBER [deploy_svc_projectname];
```

## Step 6: Protect Main Branch

Go to: Settings > Repository > Protected branches

- [ ] Ensure `main` is protected
- [ ] Set "Allowed to merge" appropriately
- [ ] Set "Allowed to push" appropriately

## Step 7: First Migration

1. Create `migrations/V001__your_first_change.sql`
2. Create `rollback/R001__undo_first_change.sql`
3. Commit and push
4. Verify pipeline passes

## Step 8: Verify

- [ ] Pipeline runs on push
- [ ] Lint stage passes
- [ ] Dry-run stage passes
- [ ] Deploy-to-dev passes
- [ ] Verification checks pass
- [ ] Deploy-to-test works (manual)
- [ ] Deploy-to-prod works (manual)
