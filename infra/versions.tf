terraform {
  # 1.7 for `for_each` on an import block (imports.tf).
  required_version = ">= 1.7"

  # State lives in HCP Terraform so CI and a laptop share it. The workspace
  # runs in "local" execution mode: HCP only stores the state, and this
  # machine or the runner does the work with its own GITHUB_TOKEN. The
  # organization and workspace come from TF_CLOUD_ORGANIZATION and
  # TF_WORKSPACE, so they are not written here.
  cloud {}

  required_providers {
    github = {
      source  = "integrations/github"
      version = "~> 6.6"
    }
  }
}

# The token comes from GITHUB_TOKEN (`export GITHUB_TOKEN=$(gh auth token)`).
provider "github" {
  owner = "gotofritz"
}
