pipeline {
    agent any

    environment {
        DOCKERHUB_CREDS = 'dockerhub-credentials'
        IMAGE_NAME      = 'pendekin'
        SHORT_SHA       = ''
        TAG_VERSION     = ''
        TAG_LATEST      = 'latest'
        APP_URL         = 'http://127.0.0.1:8000'
        SAMPLE_CODE     = 'ready245'
    }

    stages {
        stage('Checkout') {
            steps {
                checkout scm
                script {
                    SHORT_SHA   = sh(script: 'git rev-parse --short HEAD', returnStdout: true).trim()
                    TAG_VERSION = "${env.BUILD_NUMBER}-${SHORT_SHA}"
                }
            }
        }

        stage('Test') {
            steps {
                sh '''
                    echo "Menjalankan automated test melalui stage tester Dockerfile..."
                    docker build --target tester -t ${IMAGE_NAME}:tester-${TAG_VERSION} .
                '''
            }
        }

        stage('Build Image') {
            steps {
                withCredentials([usernamePassword(credentialsId: "${DOCKERHUB_CREDS}", usernameVariable: 'DOCKERHUB_CREDS_USR', passwordVariable: 'DOCKERHUB_CREDS_PSW')]) {
                    sh '''
                        docker build \
                            --target runtime \
                            -t ${DOCKERHUB_CREDS_USR}/${IMAGE_NAME}:${TAG_VERSION} \
                            -t ${DOCKERHUB_CREDS_USR}/${IMAGE_NAME}:${TAG_LATEST} \
                            .
                    '''
                }
            }
        }

        stage('Push Image') {
            steps {
                withCredentials([usernamePassword(credentialsId: "${DOCKERHUB_CREDS}", usernameVariable: 'DOCKERHUB_CREDS_USR', passwordVariable: 'DOCKERHUB_CREDS_PSW')]) {
                    sh '''
                        echo "$DOCKERHUB_CREDS_PSW" | docker login -u "$DOCKERHUB_CREDS_USR" --password-stdin
                        docker push ${DOCKERHUB_CREDS_USR}/${IMAGE_NAME}:${TAG_VERSION}
                        docker push ${DOCKERHUB_CREDS_USR}/${IMAGE_NAME}:${TAG_LATEST}
                    '''
                }
            }
        }

        stage('Deploy') {
            steps {
                sh '''
                    docker compose -f compose.yaml up -d --build --remove-orphans
                '''
            }
        }

        stage('Smoke Test') {
            steps {
                sh '''
                    set -e
                    HEALTH_CODE=$(curl -s -o /dev/null -w "%{http_code}" "${APP_URL}/health")
                    echo "Status /health: ${HEALTH_CODE}"
                    test "$HEALTH_CODE" = "200"

                    REDIRECT_CODE=$(curl -s -o /dev/null -w "%{http_code}" "${APP_URL}/${SAMPLE_CODE}")
                    echo "Status /${SAMPLE_CODE}: ${REDIRECT_CODE}"
                    test "$REDIRECT_CODE" = "302"
                '''
            }
        }
    }

    post {
        success {
            echo "Pipeline BERHASIL (Build #${env.BUILD_NUMBER}) | Tag: ${TAG_VERSION} & ${TAG_LATEST}"
        }
        failure {
            echo "Pipeline GAGAL pada Build #${env.BUILD_NUMBER}. Periksa console log untuk detail error."
        }
        always {
            sh '''
                docker rmi ${IMAGE_NAME}:tester-${TAG_VERSION} 2>/dev/null || true
                docker logout || true
            '''
            cleanWs()
        }
    }
}
