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
                    def fullCommit = bat(
                        script: '@git rev-parse HEAD',
                        returnStdout: true
                    ).trim()

                    env.SHORT_SHA = fullCommit.take(7)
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

                        docker build --target runtime ^
                            -t %DOCKERHUB_CREDS_USR%/%IMAGE_NAME%:%TAG_VERSION% ^
                            -t %DOCKERHUB_CREDS_USR%/%IMAGE_NAME%:%TAG_LATEST% .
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
                        $user = $env:DOCKERHUB_CREDS_USR
                        $pass = $env:DOCKERHUB_CREDS_PSW

                        $image = "$user/pendekin"
                        $tagVersion = $env:TAG_VERSION
                        $tagLatest = $env:TAG_LATEST

                        Write-Output "Login ke Docker Hub..."

                        $pass | docker login -u $user --password-stdin

                        if ($LASTEXITCODE -ne 0) {
                            Write-Error "Docker Hub login gagal."
                            exit 1
                        }

                        Write-Output "Push image: ${image}:${tagVersion}"

                        docker push "${image}:${tagVersion}"

                        if ($LASTEXITCODE -ne 0) {
                            Write-Error "Push tag version gagal."
                            exit 1
                        }

                        Write-Output "Push image: ${image}:${tagLatest}"

                        docker push "${image}:${tagLatest}"

                        if ($LASTEXITCODE -ne 0) {
                            Write-Error "Push tag latest gagal."
                            exit 1
                        }

                        Write-Output "Docker Hub push berhasil."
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
                    \$health = (Invoke-WebRequest `
                        -Uri "${APP_URL}/health" `
                        -UseBasicParsing
                    ).StatusCode

                    Write-Output "Status /health: \$health"

                    if (\$health -ne 200) {
                        Write-Error "Health check gagal."
                        exit 1
                    }

                    try {
                        \$resp = Invoke-WebRequest `
                            -Uri "${APP_URL}/${SAMPLE_CODE}" `
                            -MaximumRedirection 0 `
                            -UseBasicParsing

                        \$code = \$resp.StatusCode
                    }
                    catch [System.Net.WebException] {
                        \$code = [int]\$_.Exception.Response.StatusCode
                    }

                    Write-Output "Status /${SAMPLE_CODE}: \$code"

                    if (\$code -ne 302) {
                        Write-Error "Redirect test gagal."
                        exit 1
                    }

                    Write-Output "Smoke Test berhasil."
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
