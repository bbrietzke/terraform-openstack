mock_provider "openstack" {}

run "one_secret_per_name" {
  command = plan

  variables {
    secrets = {
      "db-password" = "abc"
      "ssh-key"     = "line 1\nline 2\n"
    }
  }

  assert {
    condition     = toset(keys(openstack_keymanager_secret_v1.this)) == toset(["db-password", "ssh-key"])
    error_message = "Expected one secret per name."
  }

  assert {
    condition     = nonsensitive(openstack_keymanager_secret_v1.this["ssh-key"].payload) == "line 1\nline 2\n"
    error_message = "The value must be saved unchanged."
  }
}

run "no_secrets" {
  command = plan

  variables {
    secrets = {}
  }

  assert {
    condition     = length(openstack_keymanager_secret_v1.this) == 0
    error_message = "Expected no secrets."
  }
}

run "empty_value_is_refused" {
  command = plan

  variables {
    secrets = { "db-password" = "" }
  }

  expect_failures = [var.secrets]
}
