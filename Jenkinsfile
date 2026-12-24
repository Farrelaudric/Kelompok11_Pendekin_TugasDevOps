pipeline {
    agent any

    options {
        timestamps()
        disableConcurrentBuilds()
    }

    environment {
        IMAGE_NAME               = 'farrelaudric/pendekin-app'
        DOCKERHUB_USERNAME       = 'farrelaudric'
        TAG_LATEST               = 'latest'
        APP_URL                  = 'http://127.0.0.1:8000'
        SAMPLE_CODE              = 'umkm01'
        REGISTRY_CREDENTIALS     = 'dockerhub-credentials'
        DOCKER_BIN               = 'C:\\Users\\farrelaudric\\AppData\\Local\\Programs\\DockerDesktop\\resources\\bin'
        COMPOSE_FILE             = 'compose.yaml'
        DOCKER_BUILDKIT          = '0'
        COMPOSE_DOCKER_CLI_BUILD = '0'
    }

    stages {

        stage('Checkout') {
            steps {
                checkout scm
                script {
                    env.SHORT_SHA = bat(
                        script: '@git rev-parse --short HEAD',
                        returnStdout: true
                    ).trim()
                }
                bat '''
                    @echo off
                    echo Build Number : %BUILD_NUMBER%
                    echo Short SHA    : %SHORT_SHA%
                    echo Image Target : %IMAGE_NAME%:%BUILD_NUMBER% ^| %IMAGE_NAME%:%SHORT_SHA% ^| %IMAGE_NAME%:%TAG_LATEST%
                '''
            }
        }

        stage('Test') {
            steps {
                bat '''
                    @echo off
                    set "PATH=%DOCKER_BIN%;%PATH%"

                    echo User Jenkins : %USERNAME%
                    echo Docker Dir   : %DOCKER_BIN%

                    if not exist "%DOCKER_BIN%\\docker.exe" (
                        echo docker.exe tidak ditemukan di %DOCKER_BIN%
                        exit /b 1
                    )

                    echo ========================================
                    echo TEST
                    echo ========================================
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
                '''
            }
        }

        stage('Build Image') {
            steps {
                bat '''
                    @echo off
                    set "PATH=%DOCKER_BIN%;%PATH%"

                    echo ========================================
                    echo BUILD IMAGE
                    echo ========================================

                    "%DOCKER_BIN%\\docker.exe" build --target runtime ^
                        -t %IMAGE_NAME%:%BUILD_NUMBER% ^
                        -t %IMAGE_NAME%:%SHORT_SHA% ^
                        -t %IMAGE_NAME%:%TAG_LATEST% .

                    if %ERRORLEVEL% NEQ 0 (
                        echo Build image gagal.
                        exit /b 1
                    )

                    echo Build image berhasil:
                    echo - %IMAGE_NAME%:%BUILD_NUMBER%
                    echo - %IMAGE_NAME%:%SHORT_SHA%
                    echo - %IMAGE_NAME%:%TAG_LATEST%
                '''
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

                            $loginUser = if ([string]::IsNullOrWhiteSpace($env:DOCKER_USER)) {
                                $env:DOCKERHUB_USERNAME
                            } else {
                                $env:DOCKER_USER.Trim()
                            }

                            $token = $env:DOCKER_PASS.Trim()

                            # Isolasi DOCKER_CONFIG agar tidak bentrok dengan credential helper user Windows
                            $isolatedDockerConfig = Join-Path $env:WORKSPACE ".docker-jenkins-$env:BUILD_NUMBER"
                            New-Item -ItemType Directory -Force -Path $isolatedDockerConfig | Out-Null
                            $env:DOCKER_CONFIG = $isolatedDockerConfig

                            # Buat config.json bersih tanpa credsStore
                            $configPath = Join-Path $isolatedDockerConfig 'config.json'
                            '{}' | Set-Content -Path $configPath -Encoding ASCII

                            Write-Output "========================================"
                            Write-Output "LOGIN & PUSH KE DOCKER HUB ($loginUser)"
                            Write-Output "========================================"

                            $token | & $dockerExe login -u $loginUser --password-stdin
                            if ($LASTEXITCODE -ne 0) {
                                throw "Docker login gagal."
                            }

                            try {
                                $tags = @(
                                    "$($env:IMAGE_NAME):$($env:BUILD_NUMBER)",
                                    "$($env:IMAGE_NAME):$($env:SHORT_SHA)",
                                    "$($env:IMAGE_NAME):$($env:TAG_LATEST)"
                                )

                                foreach ($tag in $tags) {
                                    Write-Output "Push image: $tag"
                                    & $dockerExe push $tag
                                    if ($LASTEXITCODE -ne 0) {
                                        throw "Push gagal untuk $tag"
                                    }
                                }
                            }
                            finally {
                                & $dockerExe logout 2>$null | Out-Null
                                if (Test-Path $isolatedDockerConfig) {
                                    Remove-Item -Recurse -Force $isolatedDockerConfig -ErrorAction SilentlyContinue
                                }
                            }

                            Write-Output "Docker Hub push berhasil."
                        '''
                    }
                }
            }
        }

        stage('Deploy') {
            steps {
                bat '''
                    @echo off
                    set "PATH=%DOCKER_BIN%;%PATH%"
                    set "COMPOSE_EXE=%DOCKER_BIN%\\docker-compose.exe"
                    set "IMAGE_TAG=%BUILD_NUMBER%"

                    echo ========================================
                    echo DEPLOY DOCKER COMPOSE (PULL ONLY)
                    echo ========================================

                    "%DOCKER_BIN%\\docker.exe" compose version >nul 2>nul
                    if %ERRORLEVEL% EQU 0 (
                        "%DOCKER_BIN%\\docker.exe" compose -f %COMPOSE_FILE% pull app
                        if %ERRORLEVEL% NEQ 0 exit /b 1

                        "%DOCKER_BIN%\\docker.exe" compose -f %COMPOSE_FILE% up -d --no-build --remove-orphans
                        if %ERRORLEVEL% NEQ 0 exit /b 1
                    ) else if exist "%COMPOSE_EXE%" (
                        "%COMPOSE_EXE%" -f %COMPOSE_FILE% pull app
                        if %ERRORLEVEL% NEQ 0 exit /b 1

                        "%COMPOSE_EXE%" -f %COMPOSE_FILE% up -d --no-build --remove-orphans
                        if %ERRORLEVEL% NEQ 0 exit /b 1
                    ) else (
                        echo Docker Compose tidak ditemukan.
                        exit /b 1
                    )

                    echo Menunggu container pendekin-app siap...
                    powershell -Command "Start-Sleep -Seconds 8"

                    "%DOCKER_BIN%\\docker.exe" exec pendekin-app php artisan optimize:clear
                    if %ERRORLEVEL% NEQ 0 exit /b 1

                    "%DOCKER_BIN%\\docker.exe" exec pendekin-app php artisan cache:clear
                    if %ERRORLEVEL% NEQ 0 exit /b 1

                    echo Deploy berhasil.
                '''
            }
        }

        stage('Smoke Test') {
            steps {
                powershell '''
                    $ErrorActionPreference = 'Stop'

                    Write-Output "========================================"
                    Write-Output "SMOKE TEST"
                    Write-Output "========================================"

                    $healthResponse = Invoke-WebRequest -Uri "$($env:APP_URL)/health" -UseBasicParsing
                    $health = [int]$healthResponse.StatusCode
                    Write-Output "Status /health: $health"
                    if ($health -ne 200) { throw "Health check gagal: $health" }

                    $redirectCode = & curl.exe -s -o NUL -w "%{http_code}" --max-redirs 0 "$($env:APP_URL)/$($env:SAMPLE_CODE)"
                    Write-Output "Status /$($env:SAMPLE_CODE): $redirectCode"
                    if ($redirectCode -ne "302") { throw "Redirect gagal: $redirectCode" }

                    Write-Output "Smoke Test berhasil."
                '''
            }
        }
    }

    post {
        success {
            echo "PIPELINE BERHASIL - Build #${env.BUILD_NUMBER} (${env.SHORT_SHA})"
        }
        failure {
            echo "PIPELINE GAGAL - Build #${env.BUILD_NUMBER}. Cek Console Output."
        }
        always {
            script {
                if (currentBuild.result != 'ABORTED') {
                    bat '''
                        @echo off
                        set "PATH=%DOCKER_BIN%;%PATH%"
                        "%DOCKER_BIN%\\docker.exe" rmi pendekin:tester-%BUILD_NUMBER% >nul 2>nul
                        exit /b 0
                    '''
                    cleanWs()
                }
            }
        }
    }
}
