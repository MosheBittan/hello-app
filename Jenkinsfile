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
export DOCKER_CONFIG=$(mktemp -d)
AUTH=$(printf '%s:%s' "$DH_USER" "$DH_TOKEN" | base64 | tr -d '\\n')
printf '{"auths":{"https://index.docker.io/v1/":{"auth":"%s"}}}' "$AUTH" > "$DOCKER_CONFIG/config.json"

buildctl-daemonless.sh build \
  --frontend dockerfile.v0 \
  --local context=. \
  --local dockerfile=. \
  --output type=image,name=docker.io/$DH_USER/hello-app:$BUILD_NUMBER,push=true

rm -rf "$DOCKER_CONFIG"
'''
                    }
                }
            }
        }
    }
}
