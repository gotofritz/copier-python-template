# GitHub settings

The repository's settings on GitHub, kept as Terraform. Change a setting here,
not on GitHub.

- `main.tf` and `imports.tf` are this repository's own: its name, description
  and required checks, and anything only it needs
- everything else here, and `.github/workflows/terraform.yml`, is the same in
  every repository and managed by
  frip as `github/settings`: do not edit it for one repository

The house rules are in `modules/repository/`:

- `main` is the default branch, and changes only through a pull request whose
  checks pass: those in `main.tf`, `Conventional Commit title` where
  `.github/workflows/pr-title.yml` has that job, and the last job of the shared CI,
  such as `Go checks` where `.github/workflows/ci-go.yml` has it
- squash merges only, and a branch is deleted once merged
- no `claude/…` branches: creating one or pushing to one is refused, deleting
  one is allowed
- secret scanning and push protection are on

The repository must be public: on GitHub's free plan a private one has no
rulesets. The plan fails on a private repository. Visibility is never changed
from here, and neither is GitHub Pages.

## Apply

The `Terraform` workflow (`.github/workflows/terraform.yml`) does it: a pull
request that changes `infra/`, `pr-title.yml` or a `ci-….yml` gets a plan in its run
summary, and the merge to `main` applies it.

### One-time setup

1. **HCP Terraform.** In your organization, create a workspace for this
   repository (CLI-driven) and set its execution mode to **Local**: HCP then
   only stores the state. Do not reuse another repository's workspace, or the
   plan will want to destroy that repository's settings.
2. **Repository variables and secrets** (Settings, Secrets and variables,
   Actions):

   | Name | Kind | What |
   | --- | --- | --- |
   | `TF_CLOUD_ORGANIZATION` | variable | the HCP Terraform organization |
   | `TF_WORKSPACE` | variable | this repository's workspace |
   | `TF_API_TOKEN` | secret | an HCP Terraform user or team token; an organization token cannot save state, so the apply would fail |
   | `TF_GITHUB_TOKEN` | secret | a fine-grained GitHub token for this repository only, with *Administration: read and write* |

   The built-in `GITHUB_TOKEN` cannot change settings or rulesets. The GitHub
   token expires: put its date in a reminder.
3. Re-run the `Terraform` workflow on the pull request and read its plan. The
   merge applies it.

To plan by hand, with the same state:

```bash
cd infra
export GITHUB_TOKEN=$(gh auth token) TF_CLOUD_ORGANIZATION=<org> TF_WORKSPACE=<workspace>
terraform login
terraform init
terraform plan
```

After the first apply nobody, the owner included, pushes to `main` directly.

## What it does not cover

Terraform leaves these as they are: Actions permissions, secrets and variables;
Dependabot alerts; environments, webhooks, deploy keys and collaborators;
visibility and Pages; labels, unless `main.tf` sets some. A repository that
needs one of them adds its own resource to `main.tf`.
