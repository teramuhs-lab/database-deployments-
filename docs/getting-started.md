# Getting Started

This guide walks you through setting up GitLab to run the database deployment pipeline.

## Prerequisites

- A GitLab account (free tier works fine)
- A GitLab Runner with:
  - Windows OS (for PowerShell and sqlcmd)
  - `sqlcmd` installed ([SQL Server Command Line Utilities](https://learn.microsoft.com/en-us/sql/tools/sqlcmd/sqlcmd-utility))
  - The `windows` tag configured (our pipeline looks for this tag)
- A Dev and/or Test SQL Server instance to deploy to

## Step 1: Create a GitLab Project

1. Log into GitLab
2. Click **New Project** → **Create blank project**
3. Name it something like `database-deployments`
4. Set visibility to **Private** (it contains database scripts)
5. Click **Create project**

## Step 2: Push This Repository

```bash
# From this project's folder on your machine:
git init
git remote add origin https://gitlab.com/your-username/database-deployments.git
git add .
git commit -m "Initial commit: pipeline structure and sample migration"
git push -u origin main
```

## Step 3: Set Up CI/CD Variables

This is where you tell the pipeline HOW to connect to your databases — without putting secrets in code.

1. Go to your GitLab project
2. Navigate to **Settings → CI/CD**
3. Expand the **Variables** section
4. Add each variable:

| Variable | Value | Options |
|---|---|---|
| `DEV_DB_SERVER` | Your Dev server hostname | — |
| `DEV_DB_NAME` | Your Dev database name | — |
| `TEST_DB_SERVER` | Your Test server hostname | — |
| `TEST_DB_NAME` | Your Test database name | — |
| `DB_USER` | SQL login username | — |
| `DB_PASSWORD` | SQL login password | Check **Mask variable** |

### Why CI/CD Variables?

As a DBA, you might be used to connection strings in config files or SSMS saved connections. In CI/CD:
- Variables are **encrypted at rest** in GitLab
- **Masked** variables don't appear in job logs (no password leaks)
- **Protected** variables only work on protected branches (like `main`)
- You can have different values per environment without changing code

## Step 4: Understand GitLab Runners

A **Runner** is a machine that executes your pipeline jobs. Think of it as a remote computer that GitLab sends work to.

### Types of Runners

| Type | Description | When to Use |
|---|---|---|
| **Shared** | Provided by GitLab (usually Linux) | Not ideal — we need Windows + sqlcmd |
| **Project** | You install on your own Windows machine | Best for getting started |
| **Group** | Shared across multiple projects | Good for teams |

### Installing a Project Runner

1. Go to **Settings → CI/CD → Runners**
2. Click **New project runner**
3. Select **Windows** as the platform
4. Add the tag `windows`
5. Follow the installation instructions GitLab provides
6. Install `sqlcmd` on the runner machine if not already present

The runner registration will give you a command like:
```powershell
.\gitlab-runner.exe register --url https://gitlab.com --token YOUR_TOKEN
```

## Step 5: Run Your First Pipeline

1. Make any change (even edit the README)
2. Commit and push to `main`
3. Go to **CI/CD → Pipelines**
4. You should see a pipeline with 4 stages

### Reading Pipeline Results

- **Green check**: Job passed
- **Red X**: Job failed (click to see the error)
- **Blue play button**: Manual job waiting for approval
- **Gray circle**: Job hasn't run yet (waiting for previous stage)

Click on any job name to see its full output — this is where you'll see the sqlcmd results, error messages, and PRINT statements from your SQL scripts.

## Common First-Time Issues

### "This job is stuck because you don't have any active runners"
You need to register a Runner. See Step 4.

### "sqlcmd: command not found"
Install SQL Server Command Line Utilities on your Runner machine.

### Pipeline shows "passed" but nothing happened to the database
Check that your CI/CD variables are set correctly and the Runner can reach your SQL Server (network/firewall).
