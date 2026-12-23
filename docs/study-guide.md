# Snowflake Platform Kit (`snowflake-platform-kit`) — Q1, Q2, Q3 & Q4 Study Guide

This study guide consolidates the architecture, security model, technical milestones, troubleshooting lessons, and interview-ready talking points for **Q1** (Foundation, RBAC & Guardrails), **Q2** (AI-Assisted Provisioning & Observability), **Q3** (Declarative Infrastructure with Terraform), and **Q4** (CI/CD, Multi-Environment OIDC & HCP Terraform) of the **`snowflake-platform-kit`** project.

## Executive Summary (The 30-Second Elevator Pitch)

> “I built **snowflake-platform-kit**, a deterministic, AI-assisted Snowflake infrastructure provisioning platform modeled after enterprise governance principles. Instead of letting an LLM generate raw DDL, I put Gemini CLI in front of parameterized SQL templates guarded by Python regex validation, pytest unit tests, dry-run-first execution, and human-in-the-loop approval. Every stack is isolated with its own `OPS.RUN_LOG` audit trail and FinOps resource monitor. In Q3, I migrated the core infrastructure to declarative, state-tracked Terraform using the official Snowflake provider (`v2.25.0`) with least-privilege `PROJECT_ADMIN` authentication. In Q4, I built a triple-environment CI/CD pipeline (DEV, TST, PRD) orchestrated by GitHub Actions, backed by HCP Terraform remote state with Local execution mode, and secured via keyless Snowflake OIDC workload identity with environment-isolated service users.”

---

## Q1 Milestone Report: Foundation, RBAC & Guardrails

### 1. Infrastructure Summary (What Was Built in Q1)

* **Repository Structure & Local Tooling:** Established `C:\dev\snowflake-platform-kit` using Git Bash, Snowflake CLI (`snow`), and Python for repeatable local development and automation.
* **Privilege-Separated SQL Templates:**
  * `stack_infra.sql`: Core database, schemas (`RAW`, `ANALYTICS`, `OPS`), and compute warehouse provisioning.
  * `finops_monitors.sql`: Cost-control resource monitors isolated from day-to-day infrastructure DDL.
  * `logging.sql`: Per-stack observability setup (`OPS.RUN_LOG`).
* **Least-Privilege RBAC Model:**
  * Custom `PROJECT_ADMIN` role (explicitly without `MANAGE GRANTS`) owns and operates project databases, schemas, warehouses, and `OPS` objects.
  * `ACCOUNTADMIN` is restricted strictly to account-level FinOps tasks (creating and attaching resource monitors).
* **Deterministic Rendering & Validation (`render_sql.py`):**
  * Enforces strict regex validation on SQL identifiers to block injection and malformed object names.
  * Enforces a dry-run-first contract so SQL is previewed before execution.
  * Fails loudly if any template placeholder remains unresolved.
* **Automated Unit Testing (`pytest`):**
  * `test_stack_infra_renders_cleanly` — confirms valid inputs produce clean, executable SQL.
  * `test_rejects_sql_injection_characters` — verifies malicious/invalid characters are blocked before reaching Snowflake.
  * `test_fails_on_unresolved_placeholder` — prevents partial or broken SQL from being emitted.

### 2. Potential Q1 Interview Questions & Strong Answers

* **Q: Why did you build a custom `PROJECT_ADMIN` role without `MANAGE GRANTS`?**
  * **Strong Answer:** `MANAGE GRANTS` is a very powerful privilege in Snowflake that allows a role to grant or revoke privileges on any object in the account—effectively creating a path to privilege escalation. By omitting `MANAGE GRANTS` from `PROJECT_ADMIN`, I enforce true least-privilege separation: the role can manage its own project stack objects without being able to alter account-wide security posture.
* **Q: Why do you validate SQL identifiers with regex in Python if Snowflake already parses SQL?**
  * **Strong Answer:** Shift-left security and blast-radius reduction. Waiting for Snowflake to fail at runtime means you have already opened a connection and sent potentially dangerous statements (like stacked queries or DDL injection). Regex validation in `render_sql.py` guarantees that only expected identifier characters ever enter the template rendering pipeline.
* **Q: What is the benefit of failing on unresolved placeholders in your templating script?**
  * **Strong Answer:** It eliminates silent configuration bugs. If a variable like `{{ENV_NAME}}` or `{{PROJECT_NAME}}` is missing, rendering should stop immediately rather than sending broken SQL or accidentally creating an object literally named `DEV_{{PROJECT_NAME}}_DB`.
* **Q: How do you test infrastructure SQL locally without spending Snowflake credits?**
  * **Strong Answer:** By separating SQL generation from SQL execution. Using `pytest` against `render_sql.py` lets me test rendering logic, identifier sanitization, and failure modes locally in milliseconds with zero cloud cost before running anything against Snowflake.

---

## Q2 Milestone Report: AI-Assisted Provisioning & Observability

### 1. Infrastructure Summary (What Was Built in Q2)

* **Agentic Workflow (`GEMINI.md` + `skills/new-stack.md`):** Interactive Gemini CLI workflow (running on `gemini-3.5-flash-lite` via a personal Google AI Studio API key) that reads repository guardrails, executes `render_sql.py --dry-run`, presents a preview summary, and pauses for explicit human approval before running `--apply`.
* **Per-Stack Control Plane (`OPS.RUN_LOG`):** Isolated `OPS` schema inside each project database (`DEV_LAB_DEMO_DB.OPS`, `DEV_SALES_DEMO_DB.OPS`) capturing structured provisioning audit logs (`PROJECT_NAME`, `ENV_NAME`, `ACTION`, `STATUS`, timestamp).
* **Authentication & Troubleshooting Hygiene:**
  * Configured Gemini CLI with a personal Google AI Studio key stored strictly in shell environment variables (`GEMINI_API_KEY`).
  * Practiced immediate key rotation when a key was accidentally exposed in chat.
  * Resolved CLI Auto-model hangs by explicitly selecting `gemini-3.5-flash-lite`.
* **End-to-End Live Validation (`SALES_DEMO`):**
  * Verified resource monitors under `ACCOUNTADMIN` (`credit_quota`, frequency, `notify_at`, `suspend_at`).
  * Confirmed warehouse attachment (`resource_monitor` column is populated, not `NULL`).
  * Verified database, schemas, and `OPS.RUN_LOG` audit record under `PROJECT_ADMIN`.

---

## Q3 Milestone Report: Declarative Infrastructure with Terraform

Migrated core Snowflake infrastructure provisioning from imperative SQL scripts to declarative, state-tracked **Terraform** using the official Snowflake provider (`v2.25.0` / `~> 2.0`) with least-privilege `PROJECT_ADMIN` authentication, paving the way for automated CI/CD and remote state management.

---

## Q4 Milestone Report: CI/CD, Multi-Environment OIDC & HCP Terraform

### 1. Architecture Overview

| Environment | HCP Terraform Workspace | GitHub Environment | Snowflake Service User | Trigger |
| :--- | :--- | :--- | :--- | :--- |
| **DEV** | `snowflake-platform-kit-dev` | `dev` | `SVC_GH_ACTIONS_DEV` | Push to `master` (`*.tf`) / PR / Manual |
| **TST** | `snowflake-platform-kit-tst` | `tst` | `SVC_GH_ACTIONS_TST` | Manual (`workflow_dispatch`) |
| **PRD** | `snowflake-platform-kit-prd` | `prd` | `SVC_GH_ACTIONS_PRD` | Manual (`workflow_dispatch`) |

### 2. Architectural Design & Data Flow

```mermaid
flowchart TB
    subgraph DEV_LOCAL["Local Machine (Git Bash)"]
        GIT["Commit & Push\n(noreply email enforced)"]
    end

    subgraph GH["GitHub Repository (eaaguila04/snowflake-platform-kit)"]
        direction TB
        REPO["Terraform Config\n(providers.tf, main.tf, etc.)"]

        subgraph WFS["GitHub Actions Workflows"]
            WF_DEV["deploy-dev.yml\n(push/PR/manual)"]
            WF_TST["deploy-tst.yml\n(manual dispatch)"]
            WF_PRD["deploy-prd.yml\n(manual dispatch)"]
        end

        subgraph ENVS["GitHub Environments (Isolation Boundary)"]
            ENV_DEV["dev\nTF_API_TOKEN\nSVC_GH_ACTIONS_DEV"]
            ENV_TST["tst\nTF_API_TOKEN\nSVC_GH_ACTIONS_TST"]
            ENV_PRD["prd\nTF_API_TOKEN\nSVC_GH_ACTIONS_PRD"]
        end
    end

    subgraph HCP["HCP Terraform (eaaguila04-org | Mode: Local)"]
        WS_DEV["snowflake-platform-kit-dev\n(State + tag: snowflake-platform-kit)"]
        WS_TST["snowflake-platform-kit-tst\n(State + tag: snowflake-platform-kit)"]
        WS_PRD["snowflake-platform-kit-prd\n(State + tag: snowflake-platform-kit)"]
    end

    subgraph SF["Snowflake Account (OIDC Workload Identity)"]
        U_DEV["SVC_GH_ACTIONS_DEV\nsubject: ...:environment:dev"]
        U_TST["SVC_GH_ACTIONS_TST\nsubject: ...:environment:tst"]
        U_PRD["SVC_GH_ACTIONS_PRD\nsubject: ...:environment:prd"]

        OBJ_DEV["DEV Resources\n(DEV_TF_DEMO_*)"]
        OBJ_TST["TST Resources\n(TST_TF_DEMO_*)"]
        OBJ_PRD["PRD Resources\n(PRD_TF_DEMO_*)"]
    end

    GIT --> REPO
    REPO --> WF_DEV & WF_TST & WF_PRD

    WF_DEV --> ENV_DEV
    WF_TST --> ENV_TST
    WF_PRD --> ENV_PRD

    ENV_DEV -. "TF_WORKSPACE + API Token" .-> WS_DEV
    ENV_TST -. "TF_WORKSPACE + API Token" .-> WS_TST
    ENV_PRD -. "TF_WORKSPACE + API Token" .-> WS_PRD

    ENV_DEV == "OIDC JWT" ==> U_DEV --> OBJ_DEV
    ENV_TST == "OIDC JWT" ==> U_TST --> OBJ_TST
    ENV_PRD == "OIDC JWT" ==> U_PRD --> OBJ_PRD
