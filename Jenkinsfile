pipeline {
    agent any

    options {
        timestamps()
        disableConcurrentBuilds()
    }

    environment {
        IMAGE_NAME           = 'farrelaudric/pendekin-app'
        TAG_LATEST           = 'latest'
        APP_URL              = 'http://127.0.0.1:8000'
        SAMPLE_CODE          = 'ready245'
        REGISTRY_CREDENTIALS = 'dockerhub-credentials'
        DOCKER_BIN           = 'C:\\Users\\HP\\AppData\\Local\\Programs\\DockerDesktop\\resources\\bin'
        COMPOSE_FILE         = 'compose.yaml'
        DOCKER_BUILDKIT      = '1'
        COMPOSE_DOCKER_CLI_BUILD = '1'
    }

    stages {

        stage('Checkout') {
            steps {
                checkout scm

                bat """
                    @echo off
                    echo Build Number: %BUILD_NUMBER%
                    echo Git Commit: %GIT_COMMIT%
                    echo Image Tag: %IMAGE_NAME%:%BUILD_NUMBER%
                """
            }
        }

        stage('Test') {
            steps {
                bat """
                    @echo off
                    set "PATH=%DOCKER_BIN%;%PATH%"

                    if not exist "%DOCKER_BIN%\\docker.exe" (
                        echo docker.exe tidak ditemukan di %DOCKER_BIN%
                        exit /b 1
                    )

                    echo ========================================
                    echo TEST
                    echo ========================================
                    echo Menjalankan pengujian Docker stage tester...

                    "%DOCKER_BIN%\\docker.exe" build --target tester ^
                        -t pendekin:tester-%BUILD_NUMBER% .

                    if %ERRORLEVEL% NEQ 0 (
                        echo Build stage tester gagal.
                        exit /b 1
                    )

                    "%DOCKER_BIN%\\docker.exe" run --rm pendekin:tester-%BUILD_NUMBER% ^
                        php artisan test

                    if %ERRORLEVEL% NEQ 0 (
                        echo Pengujian Laravel gagal.
                        exit /b 1
                    )

                    echo Test berhasil.
                """
            }
        }

        stage('Build Image') {
            steps {
                bat """
                    @echo off
                    set "PATH=%DOCKER_BIN%;%PATH%"

                    echo ========================================
                    echo BUILD IMAGE
                    echo ========================================

                    "%DOCKER_BIN%\\docker.exe" build --target runtime ^
                        -t %IMAGE_NAME%:%BUILD_NUMBER% ^
                        -t %IMAGE_NAME%:%TAG_LATEST% .

                    if %ERRORLEVEL% NEQ 0 (
                        echo Build image gagal.
                        exit /b 1
                    )

                    echo Build image berhasil.
                    echo Image: %IMAGE_NAME%:%BUILD_NUMBER%
                    echo Image: %IMAGE_NAME%:%TAG_LATEST%
                """
            }
        }

        stage('Push Image') {
            steps {
                script {
                    withCredentials([usernamePassword(
                        credentialsId: env.REGISTRY_CREDENTIALS,
                        usernameVariable: 'DOCKER_USER',
                        passwordVariable: 'DOCKER_PASS'
                    )]) {
                        powershell '''
                            $ErrorActionPreference = 'Stop'
                            $dockerExe = Join-Path $env:DOCKER_BIN 'docker.exe'

                            if (-not (Test-Path $dockerExe)) {
                                throw "docker.exe tidak ditemukan di $dockerExe"
                            }

                            Write-Output "========================================"
                            Write-Output "LOGIN & PUSH KE DOCKER HUB"
                            Write-Output "========================================"

                            $env:DOCKER_PASS | & $dockerExe login -u $env:DOCKER_USER --password-stdin
                            if ($LASTEXITCODE -ne 0) {
                                throw "Docker login gagal."
                            }

                            try {
                                $tagBuild  = "$($env:IMAGE_NAME):$($env:BUILD_NUMBER)"
                                $tagLatest = "$($env:IMAGE_NAME):$($env:TAG_LATEST)"

                                Write-Output "Push image: $tagBuild"
                                & $dockerExe push $tagBuild
                                if ($LASTEXITCODE -ne 0) {
                                    throw "Push tag build gagal."
                                }

                                Write-Output "Push image: $tagLatest"
                                & $dockerExe push $tagLatest
                                if ($LASTEXITCODE -ne 0) {
                                    throw "Push tag latest gagal."
                                }
                            }
                            finally {
                                & $dockerExe logout | Out-Null
                            }

                            Write-Output "Docker Hub push berhasil."
                        '''
                    }
                }
            }
        }

        stage('Deploy') {
            steps {
                bat """
                    @echo off
                    set "PATH=%DOCKER_BIN%;%PATH%"
                    set "COMPOSE_EXE=%DOCKER_BIN%\\docker-compose.exe"
                    set "IMAGE_TAG=%BUILD_NUMBER%"

                    echo ========================================
                    echo DEPLOY DOCKER COMPOSE (IMAGE-BASED)
                    echo ========================================

                    "%DOCKER_BIN%\\docker.exe" compose version >nul 2>nul
                    if %ERRORLEVEL% EQU 0 (
                        "%DOCKER_BIN%\\docker.exe" compose -f %COMPOSE_FILE% pull app
                        if %ERRORLEVEL% NEQ 0 exit /b 1

                        "%DOCKER_BIN%\\docker.exe" compose -f %COMPOSE_FILE% up -d --no-build --remove-orphans
                        if %ERRORLEVEL% NEQ 0 exit /b 1
                    ) else if exist "%COMPOSE_EXE%" (
                        "%COMPOSE_EXE%" -f %COMPOSE_FILE% pull app
                        if %ERRORLEVEL% NEQ - 0 exit /b 1

                        "%COMPOSE_EXE%" -f %COMPOSE_FILE% up -d --no-build --remove-orphans
                        if %ERRORLEVEL% NEQ 0 exit /b 1
                    ) else (
                        echo Docker Compose tidak ditemukan di %DOCKER_BIN% maupun plugin docker.exe.
                        exit /b 1
                    )

                    echo Menunggu container pendekin-app siap...
                    powershell -Command "Start-Sleep -Seconds 8"

                    "%DOCKER_BIN%\\docker.exe" exec pendekin-app php artisan optimize:clear
                    if %ERRORLEVEL% NEQ 0 (
                        echo Pembersihan Laravel cache gagal.
                        exit /b 1
                    }

                    "%DOCKER_BIN%\\docker.exe" exec pendekin-app php artisan cache:clear
                    if %ERRORLEVEL% NEQ 0 (
                        echo Cache application gagal dibersihkan.
                        exit /b 1
                    )

                    echo Deploy berhasil.
                """
            }
        }

        stage('Smoke Test') {
            steps {
                powershell '''
                    $ErrorActionPreference = 'Stop'

                    Write-Output "========================================"
                    Write-Output "SMOKE TEST"
                    Write-Output "========================================"

                    Write-Output "Memeriksa endpoint /health..."
                    $healthResponse = Invoke-WebRequest -Uri "$($env:APP_URL)/health" -UseBasicParsing
                    $health = [int]$healthResponse.StatusCode
                    Write-Output "Status /health: $health"

                    if ($health -ne 200) {
                        throw "Health check gagal. Status: $health"
                    }

                    Write-Output "Memeriksa redirect /$($env:SAMPLE_CODE)..."
                    $redirectCode = & curl.exe -s -o NUL -w "%{http_code}" --max-redirs 0 "$($env:APP_URL)/$($env:SAMPLE_CODE)"
                    Write-Output "Status /$($env:SAMPLE_CODE): $redirectCode"

                    if ($redirectCode -ne "302") {
                        throw "Redirect test gagal. Status yang diterima: $redirectCode"
                    }

                    Write-Output "Smoke Test berhasil."
                '''
            }
        }
    }

    post {
        success {
            echo "========================================"
            echo "PIPELINE BERHASIL - Build #${env.BUILD_NUMBER}"
            echo "Image: ${env.IMAGE_NAME}:${env.BUILD_NUMBER}"
            echo "Image: ${env.IMAGE_NAME}:${env.TAG_LATEST}"
            echo "========================================"
        }

        failure {
            echo "========================================"
            echo "PIPELINE GAGAL - Build #${env.BUILD_NUMBER}"
            echo "Periksa Console Output untuk detail error."
            echo "========================================"
        }

        always {
            script {
                if (currentBuild.result != 'ABORTED') {
                    node {
                        bat """
                            @echo off
                            set "PATH=%DOCKER_BIN%;%PATH%"
                            "%DOCKER_BIN%\\docker.exe" rmi pendekin:tester-%BUILD_NUMBER% >nul 2>nul
                            exit /b 0
                        """
                        cleanWs()
                    }
                }
            }
        }
    }
}
