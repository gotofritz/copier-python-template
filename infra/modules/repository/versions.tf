terraform {
  # Without this, the module's resources use the old hashicorp/github provider,
  # which does not get the configuration in ../../versions.tf.
  required_providers {
    github = {
      source = "integrations/github"
    }
  }
}
