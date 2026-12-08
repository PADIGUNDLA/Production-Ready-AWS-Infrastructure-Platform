pipeline {
    agent any

    parameters {
        booleanParam(
            name: 'RELEASE_AND_DEPLOY',
            defaultValue: false,
            description: 'On main only: publish the scanned image and deploy the Helm chart to the configured cluster.'
        )
    }

    options {
        timestamps()
        disableConcurrentBuilds()
        buildDiscarder(logRotator(numToKeepStr: '20'))
    }

    triggers {
        pollSCM('H/5 * * * *')
    }

    environment {
        IMAGE_NAME = 'devops-dashboard'
        IMAGE_TAG = "${BUILD_NUMBER}"
    }

    stages {
        stage('Checkout') {
            steps { checkout scm }
        }

        stage('Test and build Go app') {
            steps {
                dir('app') {
                    sh 'go test ./...'
                    sh 'go vet ./...'
                    sh 'go build -trimpath -o /tmp/devops-dashboard ./cmd/server'
                }
            }
        }

        stage('Build container') {
            steps {
                sh 'docker build --pull -t "$DOCKERHUB_USERNAME/$IMAGE_NAME:$IMAGE_TAG" ./app'
            }
        }

        stage('Scan image') {
            steps {
                sh 'docker run --rm -v /var/run/docker.sock:/var/run/docker.sock -v "$HOME/.cache/trivy:/root/.cache/" aquasec/trivy:0.69.0 image --exit-code 1 --severity CRITICAL,HIGH "$DOCKERHUB_USERNAME/$IMAGE_NAME:$IMAGE_TAG"'
            }
        }

        stage('Push image') {
            when {
                allOf {
                    branch 'main'
                    expression { params.RELEASE_AND_DEPLOY }
                }
            }
            steps {
                withCredentials([usernamePassword(credentialsId: 'dockerhub-credentials', usernameVariable: 'DOCKER_USER', passwordVariable: 'DOCKER_TOKEN')]) {
                    sh '''
                      set +x
                      trap 'docker logout >/dev/null 2>&1 || true' EXIT
                      echo "$DOCKER_TOKEN" | docker login --username "$DOCKER_USER" --password-stdin
                      docker push "$DOCKERHUB_USERNAME/$IMAGE_NAME:$IMAGE_TAG"
                    '''
                }
            }
        }

        stage('Deploy with Helm') {
            when {
                allOf {
                    branch 'main'
                    expression { params.RELEASE_AND_DEPLOY }
                }
            }
            steps {
                sh '''
                  helm upgrade --install devops-dashboard ./helm/devops-dashboard \\
                    --namespace devops-demo --create-namespace \\
                    --set image.repository="$DOCKERHUB_USERNAME/$IMAGE_NAME" \\
                    --set image.tag="$IMAGE_TAG" \\
                    --atomic --timeout 10m
                '''
            }
        }
    }

    post {
        always {
            sh 'docker image rm "$DOCKERHUB_USERNAME/$IMAGE_NAME:$IMAGE_TAG" || true'
            cleanWs()
        }
    }
}
