# People

`people.yaml` lists the OpenStack projects and who can use them. An apply makes a group in Pocket ID for each project,
`openstack-<project>`, creates the people and puts them in their groups. The role is on the group with the same name in
OpenStack, which the `tenant` module makes.

**For a new project:** apply its own configuration, add its name to `projects` at the top of `people.yaml` and apply here.
Then allow the new group on the `OpenStack` client in Pocket ID, once.

| To | Change in `people.yaml` |
|---|---|
| Add a person | A new entry under `people`. The first one replaces the `{}`. Send them their link from `terraform output -json sign_in_links` |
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
