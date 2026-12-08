# hello-app

A static web page served by unprivileged nginx — the application side of the [terraform-k3s-cicd-lab](https://github.com/MosheBittan/terraform-k3s-cicd-lab) CI/CD project.

Every push to `main` is built by Jenkins, pushed to Docker Hub, and deployed by Argo CD through the [hello-app-gitops](https://github.com/MosheBittan/hello-app-gitops) repo.

---

## Files

| File | Purpose |
|---|---|
| `index.html` | The page itself |
| `Dockerfile` | `nginx-unprivileged` (slim) image — runs as non-root, listens on 8080 |
| `.dockerignore` | Allow-list: only `index.html` enters the build context |
| `Jenkinsfile` | Build, push, and update the GitOps repo |

---

## Pipeline

```
git push ──► Jenkins (pollSCM, every 2 min)
               │
               ├─ Stage 1: Build & push image
               │    BuildKit rootless → docker.io/<user>/$APP_NAME:<short-git-sha>
               │
               └─ Stage 2: Update GitOps repo
                    clone hello-app-gitops
                    update image.tag in apps/$APP_NAME/values.yaml
                    verify the change → commit → push
                         │
                         ▼
                    Argo CD syncs the new tag
```

### Configuration

Everything that differs between apps is defined once, at the top of the `Jenkinsfile`:

```groovy
environment {
    APP_NAME    = 'hello-app'
    GITOPS_REPO = 'https://github.com/MosheBittan/hello-app-gitops.git'
    VALUES_FILE = "apps/${APP_NAME}/values.yaml"
}
```

The image name, the values file, and the commit message are all derived from `APP_NAME`. To reuse this pipeline for another app, copy the `Jenkinsfile` and change only `APP_NAME`.

---

## Design Decisions

- **Image tag = short git SHA.** `BUILD_NUMBER` resets after every `terraform destroy`; the SHA is unique and links each image to its exact commit.
- **BuildKit rootless.** k3s has no Docker daemon, Kaniko is archived, and Docker-in-Docker needs a privileged container.
- **The sed is verified.** `sed` exits successfully even when nothing matched, which would give a green build that deploys nothing. A `grep -q` after it fails the build if `image.tag` was not updated.
- **Missing values file fails clearly** with `[ -f "$VALUES_FILE" ]` before the update.

## Security

- Credentials come from Jenkins (`withCredentials`), defined by JCasC from Kubernetes Secrets, which come from SSM.
- `set +x` in every `sh` block: Jenkins traces commands by default, which can leak values derived from secrets.
- `sh '''...'''` (single quotes): the shell reads secrets from the environment; Groovy never interpolates them into the command text.
- The Docker config with the auth token lives in a temp dir and is deleted after the push.