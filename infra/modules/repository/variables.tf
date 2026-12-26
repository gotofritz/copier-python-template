variable "name" {
  description = "The repository's name, under the provider's owner."
  type        = string
}

variable "description" {
  type    = string
  default = ""
}

variable "homepage_url" {
  type    = string
  default = null
}

variable "topics" {
  type    = list(string)
  default = []
}

variable "is_template" {
  description = "Whether GitHub offers the repository as a template for new ones."
  type        = bool
  default     = false
}

variable "has_issues" {
  type    = bool
  default = true
}

variable "has_projects" {
  type    = bool
  default = false
}

variable "has_wiki" {
  type    = bool
  default = false
}

variable "has_discussions" {
  type    = bool
  default = false
}

variable "default_branch" {
  type    = string
  default = "main"
}

variable "required_checks" {
  description = "The check runs a pull request into the default branch waits for, by name, besides the shared check of its title. They come from GitHub Actions."
  type        = list(string)
  default     = []
}

variable "blocked_branches" {
  description = "Branch patterns no one may create or push to; claude/** is the name a Claude Code cloud session is given."
  type        = list(string)
  default     = ["claude/**"]
}

variable "labels" {
  description = "The labels to keep as given, by name. A label not listed is left alone."
  type = map(object({
    color       = string
    description = optional(string, "")
  }))
  default = {}
}
