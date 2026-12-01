# Azure DevOps Pipeline Templates for Terraform

[![lint](https://github.com/dhramns/azure-devops-pipeline-templates/actions/workflows/lint.yml/badge.svg)](https://github.com/dhramns/azure-devops-pipeline-templates/actions/workflows/lint.yml)

Reusable YAML templates that give every infrastructure repo the same, safe delivery path:

**security scan → plan → (approval) → apply**, promoted environment by environment.

I built these to stop each team writing its own slightly different, slightly broken Terraform pipeline. A consuming repo needs about 20 lines of YAML.

## Features

- **No secrets in pipelines.** Authenticates with workload identity federation (OIDC), and the federated token goes straight to the azurerm provider and backend.
- **Plan once, apply exactly that plan.** The plan file is published as an artifact, and the apply stage applies that file, not a fresh plan.
- **Apply only when there are changes.** `terraform plan -detailed-exitcode` sets an output variable, and the apply stage is skipped when nothing changed. That means no pointless approval requests.
- **Never applies from a PR.** PR builds run the scan and the plan only.
- **Environment promotion.** `dependsOn: dev` makes `test` wait until dev has planned and either applied or skipped cleanly.
- **Approvals live in Azure DevOps Environments**, through deployment jobs, so you get approvals, business-hours checks and exclusive locks for free.
- **Security gates.** Checkov results show up in the *Tests* tab, and Gitleaks fails the run if a secret is committed.
- **Plan summary on the run page**, so reviewers can read the plan without opening logs.
- **No marketplace extensions.** Terraform is installed from HashiCorp at a pinned version.

## Flow

```mermaid
flowchart LR
  S[Security scan<br/>Checkov + Gitleaks] --> PD[Plan dev]
  PD -->|changes?| AD[Apply dev]
  PD --> PT[Plan test]
  AD --> PT
  PT -->|changes?| AT[Apply test<br/>approval]
  AT --> PP[Plan prod]
  PT --> PP
  PP -->|changes?| AP[Apply prod<br/>approval + business hours]
```

## Layout

```
templates/
├── stages/terraform-deploy.yml   # entry point: multi-environment plan/apply
├── jobs/
│   ├── terraform-plan.yml
│   ├── terraform-apply.yml       # deployment job (approvals)
│   └── security-scan.yml
└── steps/
    ├── install-terraform.yml
    └── terraform-cli.yml         # OIDC auth wrapper around AzureCLI@2
examples/
├── azure-pipelines.yml           # how a consuming repo uses the templates
└── infra/                        # tiny Terraform config to try it with
```

## Using it

1. In Azure DevOps, create an **ARM service connection** per environment using *Workload identity federation*.
2. Create **Environments** (`infra-dev`, `infra-test`, `infra-prod`) and add approvals to the ones that need them.
3. Add a GitHub service connection so pipelines can pull this repo.
4. Copy [`examples/azure-pipelines.yml`](examples/azure-pipelines.yml) into your infrastructure repo and adjust the environment list.

Pin `ref:` to a tag (for example `v1.0.0`) so a template change never surprises a consuming pipeline.

## Parameters (`stages/terraform-deploy.yml`)

| Name | Default | Description |
|---|---|---|
| `environments` | required | List of `{ name, serviceConnection, adoEnvironment, backendConfig, varFile, dependsOn? }` |
| `workingDirectory` | `$(Build.SourcesDirectory)` | Folder containing the Terraform root module |
| `terraformVersion` | `1.9.8` | Terraform CLI version |
| `runSecurityScan` | `true` | Run Checkov and Gitleaks first |
| `securitySoftFail` | `false` | Report Checkov findings without failing the run |

## Notes

- The plan artifact can contain sensitive values. Restrict who can read pipeline artifacts.
- Federated tokens are short-lived (around 10 minutes for `idToken`). For very long applies, split the root module.
