pipeline {
    agent {
        kubernetes {
            yaml '''
apiVersion: v1
kind: Pod
spec:
  containers:
  - name: maven
    image: maven:3.9-eclipse-temurin-21
    command: [sleep]
    args: [infinity]
    resources:
      limits:
        memory: "1Gi"
        cpu: "500m"
  - name: docker
    image: docker:24-dind
    securityContext:
      privileged: true
    resources:
      limits:
        memory: "1Gi"
        cpu: "500m"
  - name: helm
    image: alpine/helm:3.16.0
    command: [sleep]
    args: [infinity]
    resources:
      limits:
        memory: "512Mi"
        cpu: "500m"
'''
        }
    }

    environment {
        IMAGE_NAME = "ghcr.io/GITHUB_USERNAME/devops-learning"
        IMAGE_TAG  = "${env.GIT_COMMIT[0..6]}"
        HELM_RELEASE   = "devops-app"
        HELM_NAMESPACE = "devops-learning"
    }

    stages {
        stage('Test') {
            steps {
                container('maven') {
                    sh 'mvn test'
                }
            }
            post {
                always {
                    junit 'target/surefire-reports/*.xml'
                }
            }
        }

        stage('Build') {
            steps {
                container('maven') {
                    sh 'mvn package -DskipTests'
                }
            }
        }

        stage('Docker Build & Push') {
            steps {
                container('docker') {
                    withCredentials([usernamePassword(
                        credentialsId: 'ghcr-credentials',
                        usernameVariable: 'DOCKER_USER',
                        passwordVariable: 'DOCKER_PASS'
                    )]) {
                        sh '''
                            echo $DOCKER_PASS | docker login ghcr.io -u $DOCKER_USER --password-stdin
                            docker build -t ${IMAGE_NAME}:${IMAGE_TAG} -t ${IMAGE_NAME}:latest .
                            docker push ${IMAGE_NAME}:${IMAGE_TAG}
                            docker push ${IMAGE_NAME}:latest
                        '''
                    }
                }
            }
        }

        stage('Deploy to Kind') {
            steps {
                container('helm') {
                    sh '''
                        helm upgrade --install ${HELM_RELEASE} ./helm/devops-app \
                            --namespace ${HELM_NAMESPACE} \
                            --create-namespace \
                            --set image.repository=${IMAGE_NAME} \
                            --set image.tag=${IMAGE_TAG} \
                            --set image.pullPolicy=Always \
                            --wait \
                            --timeout 5m
                    '''
                }
            }
        }
    }

    post {
        success {
            echo "Deployment successful! Image: ${IMAGE_NAME}:${IMAGE_TAG}"
        }
        failure {
            echo "Pipeline failed. Check logs above."
        }
    }
}
