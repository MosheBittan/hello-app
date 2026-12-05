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
export DOCKER_CONFIG=$(mktemp -d)
AUTH=$(printf '%s:%s' "$DH_USER" "$DH_TOKEN" | base64 | tr -d '\\n')
printf '{"auths":{"https://index.docker.io/v1/":{"auth":"%s"}}}' "$AUTH" > "$DOCKER_CONFIG/config.json"

buildctl-daemonless.sh build \
  --frontend dockerfile.v0 \
  --local context=. \
  --local dockerfile=. \
  --output type=image,name=docker.io/$DH_USER/hello-app:$TAG,push=true

echo "Pushed image: docker.io/$DH_USER/hello-app:$TAG"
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
  clone https://github.com/MosheBittan/hello-app-gitops.git "$WORKDIR"
cd "$WORKDIR"

sed -i "s|image: docker.io/moshebittan/hello-app:.*|image: docker.io/moshebittan/hello-app:$TAG|" deployment.yaml

if git diff --quiet; then
  echo "GitOps repo already at $TAG, nothing to commit"
else
  git config user.name "Jenkins CI"
  git config user.email "jenkins@k3s-lab.local"
  git commit -am "Deploy hello-app $TAG"
  git -c credential.helper='!f() { echo "username=$GIT_USER"; echo "password=$GIT_TOKEN"; }; f' \
    push origin main
  echo "GitOps repo updated to $TAG"
fi

cd /
rm -rf "$WORKDIR"
'''
                }
            }
        }
    }
}