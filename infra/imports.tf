# What the repository already had on GitHub, adopted into Terraform's state by
# the first apply. After that, these blocks do nothing and can go.

import {
  to = module.copier-python-template.github_repository.this
  id = "copier-python-template"
}

import {
  to = module.copier-python-template.github_branch_default.this
  id = "copier-python-template"
}

import {
  to = module.copier-python-template.github_repository_ruleset.default_branch
  id = "copier-python-template:24435465"
}
