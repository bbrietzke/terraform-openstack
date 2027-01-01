mock_provider "bitwarden-secrets" {}

variables {
  project_id = "01234567-89ab-cdef-0123-456789abcdef"
}

run "one_secret_per_name" {
  command = plan

  variables {
    secrets = {
      "app/db/password" = "abc"
      "app/ssh/key"     = "line 1\nline 2\n"
    }
  }

  assert {
    condition     = toset(keys(bitwarden-secrets_secret.this)) == toset(["app/db/password", "app/ssh/key"])
    error_message = "Expected one secret per name."
  }

  assert {
    condition     = nonsensitive(bitwarden-secrets_secret.this["app/ssh/key"].value) == "line 1\nline 2\n"
    error_message = "The value must be saved unchanged."
  }

  assert {
    condition     = bitwarden-secrets_secret.this["app/db/password"].project_id == var.project_id
    error_message = "The secret must be in the given project."
  }
}

run "no_secrets" {
  command = plan

  variables {
    secrets = {}
  }

  assert {
    condition     = length(bitwarden-secrets_secret.this) == 0
    error_message = "Expected no secrets."
  }
}

run "empty_value_is_refused" {
  command = plan

  variables {
    secrets = { "app/db/password" = "" }
  }

  expect_failures = [var.secrets]
}

run "project_name_is_refused" {
  command = plan

  variables {
    project_id = "my project"
    secrets    = {}
  }

  expect_failures = [var.project_id]
}
