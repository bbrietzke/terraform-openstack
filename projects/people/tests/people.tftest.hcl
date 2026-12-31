mock_provider "pocketid" {}

variables {
  pocketid_api_token = "not-a-key"
}

run "people_file_is_valid" {
  command = plan
}

run "people_get_their_projects" {
  command = apply

  variables {
    people_file = "tests/fixtures/good.yaml"
  }

  assert {
    condition     = pocketid_group.project["empty"].name == "openstack-empty"
    error_message = "Every project must have its group, also without people."
  }

  assert {
    condition     = length(pocketid_user.this["asmith"].groups) == 2 && length(pocketid_user.this["nobody"].groups) == 0
    error_message = "People must be in the groups of their projects."
  }

  assert {
    condition     = pocketid_user.this["asmith"].disabled && !pocketid_user.this["jdoe"].disabled
    error_message = "Only people with disabled: true are blocked."
  }
}

run "administrators_are_refused" {
  command = plan

  variables {
    people_file = "tests/fixtures/admin.yaml"
  }

  expect_failures = [
    pocketid_group.project["admin"],
    pocketid_group.project["admins"],
  ]
}

run "unknown_projects_are_refused" {
  command = plan

  variables {
    people_file = "tests/fixtures/unknown.yaml"
  }

  expect_failures = [pocketid_user.this["jdoe"]]
}
