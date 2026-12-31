# One repository as these repositories are kept: squash merges only, titled
# from the pull request, branches deleted once merged; a default branch
# changed only through a pull request whose checks pass, with linear
# history; and no claude/ branches.

locals {
  # The checks of the shared workflows, which every repository with the file
  # waits for: the title, since a squash merge makes it the commit, and the last
  # job of each CI. A job is looked up by name, since a check that never reports
  # blocks every pull request.
  shared_checks = {
    "pr-title.yml"      = "Conventional Commit title"
    "ci-go.yml"         = "Go checks"
    "ci-javascript.yml" = "JavaScript checks"
    "ci-python.yml"     = "Python checks"
    "ci-swift.yml"      = "Swift checks"
  }
  found_checks = [
    for file, check in local.shared_checks : check
    if can(regex("(?m)^ +name: ${check}\\s*$", file("${path.root}/../.github/workflows/${file}")))
  ]
  required_checks = setunion(var.required_checks, local.found_checks)
}

# As it is on GitHub now, for the check on its visibility below.
data "github_repository" "current" {
  name = var.name
}

resource "github_repository" "this" {
  name         = var.name
  description  = var.description
  homepage_url = var.homepage_url
  topics       = var.topics
  is_template  = var.is_template

  has_issues      = var.has_issues
  has_projects    = var.has_projects
  has_wiki        = var.has_wiki
  has_discussions = var.has_discussions

  allow_merge_commit          = false
  allow_rebase_merge          = false
  allow_squash_merge          = true
  squash_merge_commit_title   = "PR_TITLE"
  squash_merge_commit_message = "COMMIT_MESSAGES"
  allow_auto_merge            = true
  allow_update_branch         = true
  delete_branch_on_merge      = true
  web_commit_signoff_required = false

  security_and_analysis {
    secret_scanning {
      status = "enabled"
    }
    secret_scanning_push_protection {
      status = "enabled"
    }
  }

  # Archived rather than deleted, should the block ever go.
  archive_on_destroy = true

  lifecycle {
    prevent_destroy = true

    # Never changed from here: a plan must not make a repository public or
    # private, or take its Pages site down. GitHub uses a template only to
    # create a repository, so the one it came from is not a change to make.
    ignore_changes = [visibility, pages, template]

    precondition {
      condition     = data.github_repository.current.visibility == "public"
      error_message = "${var.name} is not public. These settings need a public repository: on GitHub's free plan a private one has no rulesets. Make it public on GitHub, or leave this configuration out."
    }
  }
}

resource "github_branch_default" "this" {
  repository = github_repository.this.name
  branch     = var.default_branch
}

resource "github_repository_ruleset" "default_branch" {
  name        = "main"
  repository  = github_repository.this.name
  target      = "branch"
  enforcement = "active"

  conditions {
    ref_name {
      include = ["~DEFAULT_BRANCH"]
      exclude = []
    }
  }

  rules {
    deletion                = true
    non_fast_forward        = true
    required_linear_history = true

    pull_request {
      required_approving_review_count   = 0
      dismiss_stale_reviews_on_push     = false
      require_code_owner_review         = false
      require_last_push_approval        = false
      required_review_thread_resolution = false
      allowed_merge_methods             = ["squash"]
    }

    dynamic "required_status_checks" {
      for_each = length(local.required_checks) == 0 ? [] : [local.required_checks]

      content {
        strict_required_status_checks_policy = true
        do_not_enforce_on_create             = false

        # integration_id is the GitHub Actions app, which runs every check here.
        dynamic "required_check" {
          for_each = required_status_checks.value

          content {
            context        = required_check.value
            integration_id = 15368
          }
        }
      }
    }
  }
}

# A cloud session is told to push to claude/<something>, which is not how
# branches are named here. Deleting one stays allowed, so old ones can go.
resource "github_repository_ruleset" "blocked_branches" {
  count = length(var.blocked_branches) == 0 ? 0 : 1

  name        = "blocked branches"
  repository  = github_repository.this.name
  target      = "branch"
  enforcement = "active"

  conditions {
    ref_name {
      include = [for pattern in var.blocked_branches : "refs/heads/${pattern}"]
      exclude = []
    }
  }

  rules {
    creation = true
    update   = true
  }
}

resource "github_issue_label" "this" {
  for_each = var.labels

  repository  = github_repository.this.name
  name        = each.key
  color       = each.value.color
  description = each.value.description
}
