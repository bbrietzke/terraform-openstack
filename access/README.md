# People and projects

One place for who exists, which OpenStack projects there are, and who can use them. An apply creates people in Pocket ID,
OpenStack projects with their network and roles, and GitLab accounts and groups.

## Set up, once

1. In Pocket ID, create an API key with the scopes `users:read`, `users:write`, `users:login-codes`, `groups:read` and
   `groups:write`.
2. Copy `terraform.tfvars.example` to `terraform.tfvars` and fill in the key and the GitLab token.
3. Load your OpenStack credentials, then `terraform init` and `terraform apply`.
4. In Pocket ID, open Clients > OpenStack and add the new group `openstack_users` to its allowed user groups. Until then,
   the people made here can't sign in to OpenStack.

## Everyday changes

Edit `terraform.tfvars`, check `terraform plan`, then `terraform apply`.

| To | Change |
|---|---|
| Add a person | An entry in `users`. Send them their link from `terraform output -json sign_in_links` |
| Add a project | An entry in `projects` |
| Give someone a project | A line in its `members`: `member`, `reader` or `admin` |
| Add a GitLab group | A `gitlab` block in the project |
| Block someone | `disabled = true` on the person |
| Delete someone's accounts | Remove them from `users`, and from every project |
| Send a new link | `terraform apply -replace='pocketid_one_time_access_token.this["jdoe"]'` |

New access applies the next time someone signs in. Someone already signed in to OpenStack keeps the old access until their
session ends.

## Good to know

* **Links:** each one works once, for a week, and signs in as that person. They are also in the state file.
* **How roles work:** a project's members are in a Pocket ID group such as `openstack_web-shop_member`. Keystone has a group
  with the same name, which holds the role. OpenStack doesn't list who is in it; Pocket ID does.
* **`admin`** on any project gives power over the whole cloud, so it needs `allow_admin = true` on the project. The Pocket ID
  group `openstack-admins` is admin on every project made here.
* **Projects are never deleted.** OpenStack would leave their servers and volumes behind. To delete one, empty it, run
  `terraform state rm 'openstack_identity_project_v3.this["name"]'`, remove the entry, then delete the project by hand.
* **Your own account** and the groups made by hand in Pocket ID are not managed here, so a mistake can't lock you out.
* Projects and GitLab groups made elsewhere, such as `brietzke-me` and `platform`, take members with `existing = true`.

`terraform test` checks the rules without credentials.
