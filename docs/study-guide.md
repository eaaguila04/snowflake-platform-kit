# **Snowflake Platform Kit (snowflake-platform-kit) — Q1, Q2, Q3 & Q4 Study Guide**

This study guide consolidates the architecture, security model, technical milestones, troubleshooting lessons, and interview-ready talking points for **Q1** (Foundation, RBAC & Guardrails), **Q2** (AI-Assisted Provisioning & Observability), **Q3** (Declarative Infrastructure with Terraform), and **Q4** (CI/CD, Multi-Environment OIDC & HCP Terraform) of the **snowflake-platform-kit** project. It serves as a living reference and technical interview prep guide.

## **Executive Summary (The 30-Second Elevator Pitch)**

“I built **snowflake-platform-kit**, a deterministic, AI-assisted Snowflake infrastructure provisioning platform modeled after enterprise governance principles. Instead of letting an LLM generate raw DDL, I put Gemini CLI in front of parameterized SQL templates guarded by Python regex validation, pytest unit tests, dry-run-first execution, and human-in-the-loop approval. Every stack is isolated with its own OPS.RUN\_LOG audit trail and FinOps resource monitor. In Q3, I migrated the core infrastructure to declarative, state-tracked Terraform using the official Snowflake provider (v2.25.0) with least-privilege PROJECT\_ADMIN authentication. In Q4, I built a triple-environment CI/CD pipeline (DEV, TST, PRD) orchestrated by GitHub Actions, backed by HCP Terraform remote state with Local execution mode, and secured via keyless Snowflake OIDC workload identity with environment-isolated service users.”

## **Q1 Milestone Report: Foundation, RBAC & Guardrails**

### **1\. Infrastructure Summary (What Was Built in Q1)**

> * **Repository Structure & Local Tooling:** Established C:\\dev\\snowflake-platform-kit using Git Bash, Snowflake CLI (snow), and Python for repeatable local development and automation.  
> * **Privilege-Separated SQL Templates:**  
  * stack\_infra.sql: Core database, schemas (RAW, ANALYTICS, OPS), and compute warehouse provisioning.  
  * finops\_monitors.sql: Cost-control resource monitors isolated from day-to-day infrastructure DDL.  
  * logging.sql: Per-stack observability setup (OPS.RUN\_LOG).  
> * **Least-Privilege RBAC Model:**  
  * Custom PROJECT\_ADMIN role (explicitly without MANAGE GRANTS) owns and operates project databases, schemas, warehouses, and OPS objects.  
  * ACCOUNTADMIN is restricted strictly to account-level FinOps tasks (creating and attaching resource monitors).  
> * **Deterministic Rendering & Validation (render\_sql.py):**  
  * Enforces strict regex validation on SQL identifiers to block injection and malformed object names.  
  * Enforces a dry-run-first contract so SQL is previewed before execution.  
  * Fails loudly if any template placeholder remains unresolved.  
> * **Automated Unit Testing (pytest):**  
  * test\_stack\_infra\_renders\_cleanly — confirms valid inputs produce clean, executable SQL.  
  * test\_rejects\_sql\_injection\_characters — verifies malicious/invalid characters are blocked before reaching Snowflake.  
  * test\_fails\_on\_unresolved\_placeholder — prevents partial or broken SQL from being emitted.

### **2\. Potential Q1 Interview Questions & Strong Answers**

> * **Q: Why did you build a custom PROJECT\_ADMIN role without MANAGE GRANTS?**  
>   **Strong Answer:** MANAGE GRANTS is a very powerful privilege in Snowflake that allows a role to grant or revoke privileges on any object in the account—effectively creating a path to privilege escalation. By omitting MANAGE GRANTS from PROJECT\_ADMIN, I enforce true least-privilege separation: the role can manage its own project stack objects without being able to alter account-wide security posture.  
> * **Q: Why do you validate SQL identifiers with regex in Python if Snowflake already parses SQL?**  
>   **Strong Answer:** Shift-left security and blast-radius reduction. Waiting for Snowflake to fail at runtime means you have already opened a connection and sent potentially dangerous statements (like stacked queries or DDL injection). Regex validation in render\_sql.py guarantees that only expected identifier characters ever enter the template rendering pipeline.  
> * **Q: What is the benefit of failing on unresolved placeholders in your templating script?**  
>   **Strong Answer:** It eliminates silent configuration bugs. If a variable like {{ENV\_NAME}} or {{PROJECT\_NAME}} is missing, rendering should stop immediately rather than sending broken SQL or accidentally creating an object literally named DEV\_{{PROJECT\_NAME}}\_DB.  
> * **Q: How do you test infrastructure SQL locally without spending Snowflake credits?**  
>   **Strong Answer:** By separating SQL generation from SQL execution. Using pytest against render\_sql.py lets me test rendering logic, identifier sanitization, and failure modes locally in milliseconds with zero cloud cost before running anything against Snowflake.

## **Q2 Milestone Report: AI-Assisted Provisioning & Observability**

### **1\. Infrastructure Summary (What Was Built in Q2)**

> * **Agentic Workflow (GEMINI.md \+ skills/new-stack.md):** Interactive Gemini CLI workflow (running on gemini-3.5-flash-lite via a personal Google AI Studio API key) that reads repository guardrails, executes render\_sql.py \--dry-run, presents a preview summary, and pauses for explicit human approval before running \--apply.  
> * **Per-Stack Control Plane (OPS.RUN\_LOG):** Isolated OPS schema inside each project database (DEV\_LAB\_DEMO\_DB.OPS, DEV\_SALES\_DEMO\_DB.OPS) capturing structured provisioning audit logs (PROJECT\_NAME, ENV\_NAME, ACTION, STATUS, timestamp).  
> * **Authentication & Troubleshooting Hygiene:**  
  * Configured Gemini CLI with a personal Google AI Studio key stored strictly in shell environment variables (GEMINI\_API\_KEY).  
  * Practiced immediate key rotation when a key was accidentally exposed in chat.  
  * Resolved CLI Auto-model hangs by explicitly selecting gemini-3.5-flash-lite.  
> * **End-to-End Live Validation (SALES\_DEMO):**  
  * Verified resource monitors under ACCOUNTADMIN (credit\_quota, frequency, notify\_at, suspend\_at).  
  * Confirmed warehouse attachment (resource\_monitor column is populated, not NULL).  
  * Verified database, schemas, and OPS.RUN\_LOG audit record under PROJECT\_ADMIN.

## **Q3 Milestone Report: Declarative Infrastructure with Terraform**

Migrated core Snowflake infrastructure provisioning from imperative SQL scripts to declarative, state-tracked **Terraform** using the official Snowflake provider (v2.25.0 / \~\> 2.0) with least-privilege PROJECT\_ADMIN authentication, paving the way for automated CI/CD and remote state management.

## **Q4 Milestone Report: CI/CD, Multi-Environment OIDC & HCP Terraform**

### **1\. Architecture Overview**

| Environment | HCP Terraform Workspace | GitHub Environment | Snowflake Service User | Trigger   |
| :---- | :---- | :---- | :---- | :---- |
| **DEV** | snowflake-platform-kit-dev | dev | SVC\_GH\_ACTIONS\_DEV | Push to master (\*.tf) / PR / Manual |
| **TST** | snowflake-platform-kit-tst | tst | SVC\_GH\_ACTIONS\_TST | Manual (workflow\_dispatch) |
| **PRD** | snowflake-platform-kit-prd | prd | SVC\_GH\_ACTIONS\_PRD | Manual (workflow\_dispatch) |

### **2\. Architectural Design & Data Flow (Mermaid Diagram)**

GitHub renders this Mermaid diagram natively in Markdown inside README.md or docs/setup.md:

flowchart TB  
    subgraph DEV\_LOCAL\["Local Machine (Git Bash)"\]  
        GIT\["Commit & Push\\n(noreply email enforced)"\]  
    end

    subgraph GH\["GitHub Repository (eaaguila04/snowflake-platform-kit)"\]  
        direction TB  
        REPO\["Terraform Config\\n(providers.tf, main.tf, etc.)"\]

        subgraph WFS\["GitHub Actions Workflows"\]  
            WF\_DEV\["deploy-dev.yml\\n(push/PR/manual)"\]  
            WF\_TST\["deploy-tst.yml\\n(manual dispatch)"\]  
            WF\_PRD\["deploy-prd.yml\\n(manual dispatch)"\]  
        end

        subgraph ENVS\["GitHub Environments (Isolation Boundary)"\]  
            ENV\_DEV\["dev\\nTF\_API\_TOKEN\\nSVC\_GH\_ACTIONS\_DEV"\]  
            ENV\_TST\["tst\\nTF\_API\_TOKEN\\nSVC\_GH\_ACTIONS\_TST"\]  
            ENV\_PRD\["prd\\nTF\_API\_TOKEN\\nSVC\_GH\_ACTIONS\_PRD"\]  
        end  
    end

    subgraph HCP\["HCP Terraform (eaaguila04-org \| Mode: Local)"\]  
        WS\_DEV\["snowflake-platform-kit-dev\\n(State \+ tag: snowflake-platform-kit)"\]  
        WS\_TST\["snowflake-platform-kit-tst\\n(State \+ tag: snowflake-platform-kit)"\]  
        WS\_PRD\["snowflake-platform-kit-prd\\n(State \+ tag: snowflake-platform-kit)"\]  
    end

    subgraph SF\["Snowflake Account (OIDC Workload Identity)"\]  
        U\_DEV\["SVC\_GH\_ACTIONS\_DEV\\nsubject: ...:environment:dev"\]  
        U\_TST\["SVC\_GH\_ACTIONS\_TST\\nsubject: ...:environment:tst"\]  
        U\_PRD\["SVC\_GH\_ACTIONS\_PRD\\nsubject: ...:environment:prd"\]

        OBJ\_DEV\["DEV Resources\\n(DEV\_TF\_DEMO\_\*)"\]  
        OBJ\_TST\["TST Resources\\n(TST\_TF\_DEMO\_\*)"\]  
        OBJ\_PRD\["PRD Resources\\n(PRD\_TF\_DEMO\_\*)"\]  
    end

    GIT \--\> REPO  
    REPO \--\> WF\_DEV & WF\_TST & WF\_PRD

    WF\_DEV \--\> ENV\_DEV  
    WF\_TST \--\> ENV\_TST  
    WF\_PRD \--\> ENV\_PRD

    ENV\_DEV \-. "TF\_WORKSPACE \+ API Token" .-\> WS\_DEV  
    ENV\_TST \-. "TF\_WORKSPACE \+ API Token" .-\> WS\_TST  
    ENV\_PRD \-. "TF\_WORKSPACE \+ API Token" .-\> WS\_PRD

    ENV\_DEV \== "OIDC JWT" \==\> U\_DEV \--\> OBJ\_DEV  
    ENV\_TST \== "OIDC JWT" \==\> U\_TST \--\> OBJ\_TST  
    ENV\_PRD \== "OIDC JWT" \==\> U\_PRD \--\> OBJ\_PRD

### **3\. Key Architectural Decisions**

> * **Single Codebase, Triple Isolation:** One set of .tf files (providers.tf using workspaces { tags \= \["snowflake-platform-kit"\] }) drives all three tiers. Environment separation is enforced strictly through TF\_WORKSPACE and \-var="env\_name=\<ENV\>" at runtime.  
> * **Local Execution \+ Remote State:** HCP Terraform workspaces are set to **Local** execution mode so GitHub Actions executes terraform plan/apply directly (required for seamless GitHub OIDC token exchange with Snowflake) while HCP Terraform securely stores and locks each environment’s state file.  
> * **Zero Long-Lived Snowflake Credentials:** Authentication uses short-lived OIDC JWTs issued by https\://token.actions.githubusercontent.com. Because Snowflake’s WORKLOAD\_IDENTITY.SUBJECT accepts only a single string per user, each tier has its own TYPE \= SERVICE user (SVC\_GH\_ACTIONS\_DEV, SVC\_GH\_ACTIONS\_TST, SVC\_GH\_ACTIONS\_PRD) strictly bound to its matching GitHub Environment subject claim.  
> * **Least-Blast-Radius Secret Management:** The TF\_API\_TOKEN secret and SNOWFLAKE\_\* variables are scoped inside GitHub Environments (dev, tst, prd) rather than repository-wide secrets, making it straightforward to add environment-specific rules (like manual approval gates on prd) without touching dev or tst.  
> * **Developer Privacy Guardrail:** Local commits use the GitHub noreply alias, backed up by GitHub’s **Block command line pushes that expose my email** policy to prevent accidental exposure of personal email addresses in Git history.

### **4\. HCP Terraform (Remote State)**

> * **Organization:** eaaguila04-org  
> * **Execution Mode:** Set to **Local** on all three workspaces so GitHub Actions runs Terraform and stores state remotely in HCP Terraform.  
> * **Workspace Tags:** Each workspace is tagged with the key snowflake-platform-kit (blank value) on its **Overview** page.  
> * **providers.tf Configuration:** Uses workspaces { tags \= \["snowflake-platform-kit"\] } so the same Terraform code serves all three environments.

### **5\. Snowflake OIDC Authentication**

> * **Why 3 users?** Snowflake’s WORKLOAD\_IDENTITY.SUBJECT parameter accepts only a single string (not a list). Each environment therefore has its own TYPE \= SERVICE user granted PROJECT\_ADMIN.  
> * **Issuer:** https\://token.actions.githubusercontent.com  
> * **Subjects:**  
  * SVC\_GH\_ACTIONS\_DEV → repo:eaaguila04@31713800/snowflake-platform-kit@1506038284:environment:dev  
  * SVC\_GH\_ACTIONS\_TST → repo:eaaguila04@31713800/snowflake-platform-kit@1506038284:environment:tst  
  * SVC\_GH\_ACTIONS\_PRD → repo:eaaguila04@31713800/snowflake-platform-kit@1506038284:environment:prd

### **6\. GitHub Environments & Secrets**

Each GitHub Environment (dev, tst, prd) contains:

> * **Secret:** TF\_API\_TOKEN (HCP Terraform user API token for terraform init / state access).  
> * **Variables:** SNOWFLAKE\_ORGANIZATION\_NAME, SNOWFLAKE\_ACCOUNT\_NAME, and SNOWFLAKE\_USER (set to the matching SVC\_GH\_ACTIONS\_\* user).

### **7\. GitHub Actions Workflows (.github/workflows/)**

Each workflow (deploy-dev.yml, deploy-tst.yml, deploy-prd.yml) performs the following steps:

> 1. Declares TF\_WORKSPACE in the job-level env: block so terraform init selects the right workspace without prompting.  
> 2. Authenticates to Snowflake via snowflakedb/snowflake-actions@v3 using OIDC.  
> 3. Configures Terraform once using hashicorp/setup-terraform@v4 with cli\_config\_credentials\_token: \${{ secrets.TF\_API\_TOKEN }} **before** Terraform Init.  
> 4. Runs terraform init, validate, plan \-var="env\_name=\<ENV\>", and apply.

### **8\. Privacy & Git Configuration**

> * **GitHub Settings → Emails:** Both **Keep my email addresses private** and **Block command line pushes that expose my email** are turned **On**.  
> * **Local Git:** Configured with the private noreply alias:

git config \--global user.email "31713800+eaaguila04@users.noreply.github.com"

### **9\. Troubleshooting Notes (Lessons Learned)**

> * **Duplicate Set up Terraform step:** Only one step is needed, placed *before* Terraform Init with cli\_config\_credentials\_token.  
> * **Terraform Init prompting for workspace:** Happens if TF\_WORKSPACE is missing from the workflow’s env: block or if workspaces lack the snowflake-platform-kit tag.  
> * **Re-run all jobs vs. Run workflow:** Clicking **Re-run all jobs** re-runs the *old* commit snapshot. After editing a workflow file, always trigger a fresh run via **Actions → Run workflow**.  
> * **Post Authenticate to Snowflake via OIDC hanging:** A harmless cleanup hook in snowflakedb/snowflake-actions@v3. If it hangs after Terraform Apply succeeds, it can be safely cancelled without affecting state or Snowflake objects.  
> * **TOK\_CONSTANT\_LIST error on WORKLOAD\_IDENTITY.SUBJECT:** Snowflake only accepts a single string per service user, which is why separate SVC\_GH\_ACTIONS\_DEV/TST/PRD users were created.

### **10\. Potential Q4 Interview Questions & Strong Answers**

> * **Q: Why did you choose HCP Terraform Local execution mode instead of Remote execution mode?**  
>   **Strong Answer:** GitHub Actions provides native OIDC tokens scoped to the repository and environment. Running Terraform in Local mode inside the GitHub Actions runner allows direct keyless OIDC exchange with Snowflake without needing to pass static keys into HCP Terraform, while still giving us centralized, locked remote state in HCP Terraform.  
> * **Q: Why do you have three separate Snowflake service users instead of one shared CI/CD user?**  
>   **Strong Answer:** Two reasons: Snowflake’s WORKLOAD\_IDENTITY.SUBJECT parameter only accepts a single subject string (not a list), and separating identities per environment enforces least-privilege blast-radius containment. A compromised or misconfigured DEV workflow can never authenticate as PRD.  
> * **Q: How does a single Terraform codebase target DEV, TST, and PRD safely?**  
>   **Strong Answer:** providers.tf uses HCP Terraform workspace tags (snowflake-platform-kit), and each workflow injects its target TF\_WORKSPACE and \-var="env\_name=\<ENV\>" at runtime. State isolation is guaranteed by separate HCP Terraform workspaces and GitHub Environments.