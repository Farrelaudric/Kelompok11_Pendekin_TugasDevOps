pipeline {
    agent any

    environment {
        DOCKERHUB_CREDS = 'dockerhub-test'
        IMAGE_NAME      = 'pendekin'
        SHORT_SHA       = ''
        TAG_VERSION     = ''
        TAG_LATEST      = 'latest'
        APP_URL         = 'http://127.0.0.1:8000'
        SAMPLE_CODE     = 'ready245'
        DOCKER_BIN      = 'C:\\Program Files\\Docker\\Docker\\resources\\bin'
    }

    stages {
        stage('Checkout') {
            steps {
                checkout scm
                script {
                    def fullCommit = env.GIT_COMMIT ?: ''
                    env.SHORT_SHA = fullCommit ? fullCommit.take(7) : 'unknown'
                    env.TAG_VERSION = "${env.BUILD_NUMBER}-${env.SHORT_SHA}"
                    echo "Commit SHA: ${env.SHORT_SHA} | Tag: ${env.TAG_VERSION}"
                }
            }
        }

        stage('Test') {
            steps {
                bat """
                    set "PATH=%DOCKER_BIN%;%PATH%"
                    echo Menjalankan pengujian Docker stage tester...
                    docker build --target tester -t %IMAGE_NAME%:tester-%TAG_VERSION% .
                """
            }
        }

        stage('Build Image') {
            steps {
                withCredentials([
                    usernamePassword(
                        credentialsId: "${DOCKERHUB_CREDS}",
                        usernameVariable: 'DOCKERHUB_CREDS_USR',
                        passwordVariable: 'DOCKERHUB_CREDS_PSW'
                    )
                ]) {
                    bat """
                        set "PATH=%DOCKER_BIN%;%PATH%"
                        docker build --target runtime -t %DOCKERHUB_CREDS_USR%/%IMAGE_NAME%:%TAG_VERSION% -t %DOCKERHUB_CREDS_USR%/%IMAGE_NAME%:%TAG_LATEST% .
                    """
                }
            }
        }

        stage('Push Image') {
            steps {
                withCredentials([
                    usernamePassword(
                        credentialsId: "${DOCKERHUB_CREDS}",
                        usernameVariable: 'DOCKERHUB_CREDS_USR',
                        passwordVariable: 'DOCKERHUB_CREDS_PSW'
                    )
                ]) {
                    powershell '''
                        $env:DOCKERHUB_CREDS_PSW | docker login -u $env:DOCKERHUB_CREDS_USR --password-stdin

                        if ($LASTEXITCODE -ne 0) {
                            exit 1
                        }

                        docker push "$env:DOCKERHUB_CREDS_USR/$env:IMAGE_NAME:$env:TAG_VERSION"

                        if ($LASTEXITCODE -ne 0) {
                            exit 1
                        }

                        docker push "$env:DOCKERHUB_CREDS_USR/$env:IMAGE_NAME:$env:TAG_LATEST"

                        if ($LASTEXITCODE -ne 0) {
                            exit 1
                        }
                    '''
                }
            }
        }

        stage('Deploy') {
            steps {
                bat """
                    set "PATH=%DOCKER_BIN%;%PATH%"
                    docker compose -f compose.yaml up -d --build --remove-orphans
                """
            }
        }

        stage('Smoke Test') {
            steps {
                powershell """
                    \$health = (Invoke-WebRequest -Uri "${APP_URL}/health" -UseBasicParsing).StatusCode
                    Write-Output "Status /health: \$health"

                    if (\$health -ne 200) {
                        exit 1
                    }

                    try {
                        \$resp = Invoke-WebRequest -Uri "${APP_URL}/${SAMPLE_CODE}" -MaximumRedirection 0 -UseBasicParsing
                        \$code = \$resp.StatusCode
                    } catch [System.Net.WebException] {
                        \$code = [int]\$_.Exception.Response.StatusCode
                    }

                    Write-Output "Status /${SAMPLE_CODE}: \$code"

                    if (\$code -ne 302) {
                        exit 1
                    }
                """
            }
        }
    }

    post {
        success {
            echo "Pipeline BERHASIL (Build #${env.BUILD_NUMBER}) | Tag: ${env.TAG_VERSION} & ${env.TAG_LATEST}"
        }

        failure {
            echo "Pipeline GAGAL pada Build #${env.BUILD_NUMBER}. Periksa Console Output untuk detail error."
        }

        always {
            bat """
                set "PATH=%DOCKER_BIN%;%PATH%"
                docker rmi %IMAGE_NAME%:tester-%TAG_VERSION% 2>nul || exit 0
                docker logout 2>nul || exit 0
            """

            cleanWs()
        }
    }
}
