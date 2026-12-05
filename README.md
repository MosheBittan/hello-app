# hello-app

A minimal static site used to demonstrate a full CI/CD pipeline on k3s.
Infrastructure lives in [terraform-k3s-cicd-lab](https://github.com/MosheBittan/terraform-k3s-cicd-lab);
deployment manifests live in [hello-app-gitops](https://github.com/MosheBittan/hello-app-gitops).

## What's here
| File | Purpose |
|---|---|
| `index.html` | The page |
| `Dockerfile` | `nginx-unprivileged` (non-root, port 8080), pinned `-slim` tag |
| `.dockerignore` | Allowlist: only `index.html` is sent to the build context |
| `Jenkinsfile` | CI pipeline: build, push, update the GitOps repo |

## Pipeline
Triggered by `pollSCM` every 2 minutes (no inbound webhook needed).

| Stage | Runs in | What it does |
|---|---|---|
| Build & push image | `buildkit` container (rootless, UID 1000) | Builds the Dockerfile and pushes `moshebittan/hello-app:<short-sha>` to Docker Hub |
| Update GitOps repo | `jnlp` container | Clones `hello-app-gitops`, sets the new tag in `deployment.yaml`, commits and pushes |

Each build runs in a fresh Kubernetes agent pod that is deleted afterwards.

### Credentials used
| Jenkins credential | Used for |
|---|---|
| `dockerhub` | Pushing the image |
| `github-gitops` | Pushing the tag commit to `hello-app-gitops` |

Both are defined as code (JCasC) and backed by Kubernetes Secrets created from SSM Parameter Store.
Shell steps use `set +x` and single-quoted `sh '''...'''` so secrets are never printed or interpolated by Groovy.

## Image tags
Images are tagged with the short git commit SHA (e.g. `moshebittan/hello-app:2939283`),
so every running image traces back to its exact source commit, and tags never collide
across Jenkins rebuilds.

## Run locally
```bash
docker build -t hello-app:dev .
docker run --rm -p 8080:8080 hello-app:dev
```
Then open `http://localhost:8080`.

## Release flow
1. Change `index.html`, commit, push.
2. Within ~2 minutes Jenkins builds and pushes the image, then commits the new tag to `hello-app-gitops`.
3. ArgoCD deploys it (~3 minutes).