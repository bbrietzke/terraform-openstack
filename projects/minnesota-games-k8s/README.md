# minnesota-games-k8s

The Kubernetes cluster that runs Mastodon at minnesota.games: one control plane node and two workers, which is all the
memory of the tier `homelab`. Argo CD deploys everything else, from `minnesota-games/argocd` in GitLab.

Apply `projects/minnesota-games` first. It makes the GitLab repository, the secrets in Barbican, and the cluster's logins,
which this folder reads from its state.

```sh
terraform apply -parallelism=1 # only for a new cluster. Workers made together can push each other off every host
terraform output -raw kubeconfig > ~/.kube/minnesota-games; chmod 600 ~/.kube/minnesota-games
export KUBECONFIG=~/.kube/minnesota-games
kubectl -n argocd get applications
```

Argo CD's web page, at http://localhost:8080 with the user `admin`:
```sh
kubectl -n argocd get secret argocd-initial-admin-secret -o jsonpath='{.data.password}' | base64 -d; echo
kubectl -n argocd port-forward svc/argocd-server 8080:80
```

**Before rebuilding the cluster**, read "Restoring" in `components/mastodon-db/README.md` of the Argo CD repository.
Otherwise Mastodon starts with an empty database.
