# People

`people.yaml` lists who can use which OpenStack project. An apply creates the people in Pocket ID and puts them in the
group of each project, `openstack-<project>`. The `tenant` module makes those groups, so apply the project first.

For your first person, replace the `{}` in `people.yaml` with an entry like the example there.

| To | Change in `people.yaml` |
|---|---|
| Add a person | A new entry. Send them their link from `terraform output -json sign_in_links` |
| Give or take away a project | Their `projects` list. `[]` means none |
| Block someone | `disabled: true` |
| Delete their Pocket ID account | Remove the entry |

New access applies the next time someone signs in. For a new sign-in link, run
`terraform apply -replace='pocketid_one_time_access_token.this["jdoe"]'`.

* **Cloud administrators are not in here.** Their accounts and the group `openstack-admins` are managed by hand in Pocket ID,
  so a mistake can't lock them out.
* **Groups added by hand are removed** from the people in this file at the next apply.
* **The state holds the sign-in links.** The API key can change every user and group: only administrators should have it.

Setup: copy `terraform.tfvars.example` to `terraform.tfvars`, fill in the key and run `terraform init`. `terraform test`
checks the rules without a key.
