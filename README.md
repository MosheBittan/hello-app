# hello-app

A minimal static site used to demonstrate a full CI/CD pipeline on k3s.
Infrastructure lives in [terraform-k3s-cicd-lab](https://github.com/MosheBittan/terraform-k3s-cicd-lab).

## What's here
- `index.html`: the page
- `Dockerfile`: `nginx-unprivileged` (runs as non-root on port 8080), pinned slim tag
- `.dockerignore`: allowlist; only `index.html` is sent to the build
- `Jenkinsfile`: polls every 2 minutes, builds with rootless BuildKit, pushes to Docker Hub

## Run locally
```bash
docker build -t hello-app:dev .
docker run --rm -p 8080:8080 hello-app:dev
```

## Images
Published to Docker Hub as `moshebittan/hello-app:<short-git-sha>`.
