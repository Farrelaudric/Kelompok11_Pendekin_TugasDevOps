pipeline {
    agent any

    environment {
        DOCKERHUB_CREDS = 'dockerhub-v2'
        IMAGE_NAME      = 'pendekin'
        TAG_LATEST      = 'latest'
        APP_URL         = 'http://127.0.0.1:8000'
        SAMPLE_CODE     = 'ready245'
        DOCKER_BIN      = 'C:\\Program Files\\Docker\\Docker\\resources\\bin'
    }

    stages {

        stage('Checkout') {
            steps {
                checkout scm

                bat """
                    echo Build Number: %BUILD_NUMBER%
                    echo Image Tag: %BUILD_NUMBER%
                """
            }
        }

        stage('Test') {
            steps {
                bat """
                    set "PATH=%DOCKER_BIN%;%PATH%"

                    echo Menjalankan pengujian Docker stage tester...

                    docker build --target tester -t %IMAGE_NAME%:tester-%BUILD_NUMBER% .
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
                            -t %DOCKERHUB_CREDS_USR%/%IMAGE_NAME%:%BUILD_NUMBER% ^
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
                        Write-Output "========================================"
                        Write-Output "DIAGNOSTIK DOCKER HUB"
                        Write-Output "========================================"

                        Write-Output "Username Jenkins: $env:DOCKERHUB_CREDS_USR"

                        $passwordAvailable = -not [string]::IsNullOrEmpty(
                            $env:DOCKERHUB_CREDS_PSW
                        )

                        Write-Output "Password tersedia: $passwordAvailable"

                        if (-not $passwordAvailable) {
                            Write-Error "Password credential Jenkins tidak tersedia."
                            exit 1
                        }

                        Write-Output "Mencoba login ke Docker Hub..."

                        $env:DOCKERHUB_CREDS_PSW |
                            docker login `
                                -u $env:DOCKERHUB_CREDS_USR `
                                --password-stdin

                        if ($LASTEXITCODE -ne 0) {
                            Write-Error "Docker Hub login gagal."
                            exit 1
                        }

                        Write-Output "Docker Hub login berhasil."

                        $image = "$env:DOCKERHUB_CREDS_USR/pendekin"
                        $tagVersion = $env:BUILD_NUMBER

                        Write-Output "Push image: ${image}:${tagVersion}"

                        docker push "${image}:${tagVersion}"

                        if ($LASTEXITCODE -ne 0) {
                            Write-Error "Push tag version gagal."
                            exit 1
                        }

                        Write-Output "Push image: ${image}:latest"

                        docker push "${image}:latest"

                        if ($LASTEXITCODE -ne 0) {
                            Write-Error "Push tag latest gagal."
                            exit 1
                        }

                        Write-Output "========================================"
                        Write-Output "Docker Hub push berhasil."
                        Write-Output "========================================"
                    '''
                }
            }
        }

        stage('Deploy') {
            steps {
                bat """
                    set "PATH=%DOCKER_BIN%;%PATH%"

                    echo Menjalankan Docker Compose...

                    docker compose -f compose.yaml up -d --build --remove-orphans
                """
            }
        }

        stage('Smoke Test') {
            steps {
                powershell """
                    Write-Output "Memeriksa endpoint /health..."

                    \$health = (Invoke-WebRequest `
                        -Uri "${APP_URL}/health" `
                        -UseBasicParsing
                    ).StatusCode

                    Write-Output "Status /health: \$health"

                    if (\$health -ne 200) {
                        Write-Error "Health check gagal."
                        exit 1
                    }

                    Write-Output "Memeriksa redirect /${SAMPLE_CODE}..."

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
            echo "========================================"
            echo "PIPELINE BERHASIL"
            echo "Build #${env.BUILD_NUMBER}"
            echo "========================================"

            echo "Image: ${env.DOCKERHUB_CREDS}/${env.IMAGE_NAME}:${env.BUILD_NUMBER}"
            echo "Image: ${env.DOCKERHUB_CREDS}/${env.IMAGE_NAME}:latest"
        }

        failure {
            echo "========================================"
            echo "PIPELINE GAGAL"
            echo "Build #${env.BUILD_NUMBER}"
            echo "Periksa Console Output untuk detail error."
            echo "========================================"
        }

        always {
            bat """
                set "PATH=%DOCKER_BIN%;%PATH%"

                docker rmi %IMAGE_NAME%:tester-%BUILD_NUMBER% 2>nul || exit 0

                docker logout 2>nul || exit 0
            """

            cleanWs()
        }
    }
}
