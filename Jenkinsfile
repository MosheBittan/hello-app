pipeline {
    agent {
        kubernetes {
            yaml '''
apiVersion: v1
kind: Pod
spec:
  containers:
  - name: buildkit
    image: moby/buildkit:v0.35.1-rootless
    command: ["sleep"]
    args: ["infinity"]
    env:
    - name: BUILDKITD_FLAGS
      value: --oci-worker-no-process-sandbox
    securityContext:
      runAsUser: 1000
      runAsGroup: 1000
      seccompProfile:
        type: Unconfined
'''
        }
    }

    environment {
        APP_NAME    = 'hello-app'
        GITOPS_REPO = 'https://github.com/MosheBittan/hello-app-gitops.git'
        VALUES_FILE = "apps/${APP_NAME}/values.yaml"
    }

    triggers {
        pollSCM('H/2 * * * *')
    }

    stages {
        stage('Build & push image') {
            steps {
                withCredentials([usernamePassword(credentialsId: 'dockerhub',
                                                  usernameVariable: 'DH_USER',
                                                  passwordVariable: 'DH_TOKEN')]) {
                    container('buildkit') {
                        sh '''
set +x
TAG=$(echo "$GIT_COMMIT" | cut -c1-7)
IMAGE="docker.io/$DH_USER/$APP_NAME:$TAG"

export DOCKER_CONFIG=$(mktemp -d)
AUTH=$(printf '%s:%s' "$DH_USER" "$DH_TOKEN" | base64 | tr -d '\\n')
printf '{"auths":{"https://index.docker.io/v1/":{"auth":"%s"}}}' "$AUTH" > "$DOCKER_CONFIG/config.json"

buildctl-daemonless.sh build \
  --frontend dockerfile.v0 \
  --local context=. \
  --local dockerfile=. \
  --output type=image,name=$IMAGE,push=true

echo "Pushed image: $IMAGE"
rm -rf "$DOCKER_CONFIG"
'''
                    }
                }
            }
        }

        stage('Update GitOps repo') {
            steps {
                withCredentials([usernamePassword(credentialsId: 'github-gitops',
                                                  usernameVariable: 'GIT_USER',
                                                  passwordVariable: 'GIT_TOKEN')]) {
                    sh '''
set +x
TAG=$(echo "$GIT_COMMIT" | cut -c1-7)
WORKDIR=$(mktemp -d)

git -c credential.helper='!f() { echo "username=$GIT_USER"; echo "password=$GIT_TOKEN"; }; f' \
  clone "$GITOPS_REPO" "$WORKDIR"
cd "$WORKDIR"

# Fail with a clear message if this app has no values file in the GitOps repo
[ -f "$VALUES_FILE" ] || { echo "ERROR: $VALUES_FILE not found in the GitOps repo"; exit 1; }

# Update image.tag only in this app's values file
sed -i "s|^  tag:.*|  tag: \\"$TAG\\"|" "$VALUES_FILE"

# sed succeeds even when nothing matched, so verify the change
grep -q "tag: \\"$TAG\\"" "$VALUES_FILE" || { echo "ERROR: image.tag was not updated in $VALUES_FILE"; exit 1; }

if git diff --quiet; then
  echo "GitOps repo: $APP_NAME already at $TAG, nothing to commit"
else
  git config user.name "Jenkins CI"
  git config user.email "jenkins@k3s-lab.local"
  git commit -am "Deploy $APP_NAME $TAG"
  git -c credential.helper='!f() { echo "username=$GIT_USER"; echo "password=$GIT_TOKEN"; }; f' \
    push origin main
  echo "GitOps repo: $APP_NAME updated to $TAG"
fi

cd /
rm -rf "$WORKDIR"
'''
                }
            }
        }
    }
}