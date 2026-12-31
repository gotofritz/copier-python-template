# This repository's settings, as they were on GitHub when frip wrote this file.
# ./modules/repository has the rules every repository shares, and the default of
# each argument left out here.

module "copier-python-template" {
  source = "./modules/repository"

  name        = "copier-python-template"
  description = ""

  has_projects = true

  # The checks a pull request waits for, by job name, besides those of the shared
  # workflows, such as pr-title.yml and ci-python.yml, which the module adds.
  required_checks = []
}
