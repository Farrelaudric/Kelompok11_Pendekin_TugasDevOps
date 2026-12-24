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

        DOCKER_BIN               = 'C:/Users/farrelaudric/AppData/Local/Programs/DockerDesktop/resources/bin'

        COMPOSE_FILE             = 'compose.yaml'

        // AKTIFKAN BUILDKIT
        DOCKER_BUILDKIT          = '1'
        COMPOSE_DOCKER_CLI_BUILD = '1'
    }

    stages {

        // =========================================
        // 1. CHECKOUT
        // =========================================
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
                    echo ========================================
                    echo CHECKOUT
                    echo ========================================
                    echo Build Number : %BUILD_NUMBER%
                    echo Short SHA    : %SHORT_SHA%
                    echo Image        : %IMAGE_NAME%
                    echo BuildKit     : %DOCKER_BUILDKIT%
                '''
            }
        }

        // =========================================
        // 2. TEST
        // =========================================
        stage('Test') {
            steps {
                bat '''
                    @echo off
                    set "PATH=%DOCKER_BIN%;%PATH%"

                    echo ========================================
                    echo TEST
                    echo ========================================

                    if not exist "%DOCKER_BIN%\\docker.exe" (
                        echo Docker.exe tidak ditemukan!
                        exit /b 1
                    )

                    echo Build tester image...

                    "%DOCKER_BIN%\\docker.exe" build --target tester -t pendekin:tester-%BUILD_NUMBER% .

                    if errorlevel 1 (
                        echo Build tester gagal!
                        exit /b 1
                    )

                    echo Menjalankan Laravel test...

                    "%DOCKER_BIN%\\docker.exe" run --rm pendekin:tester-%BUILD_NUMBER% php artisan test

                    if errorlevel 1 (
                        echo Pengujian Laravel gagal!
                        exit /b 1
                    )

                    echo Test berhasil.
                '''
            }
        }

        // =========================================
        // 3. BUILD IMAGE
        // =========================================
        stage('Build Image') {
            steps {
                bat '''
                    @echo off
                    set "PATH=%DOCKER_BIN%;%PATH%"

                    echo ========================================
                    echo BUILD IMAGE
                    echo ========================================
                    echo BuildKit: %DOCKER_BUILDKIT%

                    "%DOCKER_BIN%\\docker.exe" build --target runtime ^
                        -t %IMAGE_NAME%:%BUILD_NUMBER% ^
                        -t %IMAGE_NAME%:%SHORT_SHA% ^
                        -t %IMAGE_NAME%:%TAG_LATEST% .

                    if errorlevel 1 (
                        echo Build image gagal!
                        exit /b 1
                    )

                    echo ========================================
                    echo BUILD IMAGE BERHASIL
                    echo ========================================
                    echo %IMAGE_NAME%:%BUILD_NUMBER%
                    echo %IMAGE_NAME%:%SHORT_SHA%
                    echo %IMAGE_NAME%:%TAG_LATEST%
                '''
            }
        }

        // =========================================
        // 4. PUSH IMAGE
        // =========================================
        stage('Push Image') {
            steps {
                script {
                    withCredentials([
                        usernamePassword(
                            credentialsId: env.REGISTRY_CREDENTIALS,
                            usernameVariable: 'DOCKER_USER',
                            passwordVariable: 'DOCKER_PASS'
                        )
                    ]) {
                        powershell '''
                            $ErrorActionPreference = 'Stop'

                            $dockerExe = Join-Path $env:DOCKER_BIN 'docker.exe'

                            if (-not (Test-Path $dockerExe)) {
                                throw "Docker.exe tidak ditemukan!"
                            }

                            $loginUser = $env:DOCKER_USER.Trim()
                            $token = $env:DOCKER_PASS.Trim()

                            if ([string]::IsNullOrWhiteSpace($loginUser)) {
                                throw "Username Docker Hub kosong!"
                            }

                            if ([string]::IsNullOrWhiteSpace($token)) {
                                throw "Docker Hub token kosong!"
                            }

                            # Konfigurasi Docker khusus Jenkins
                            $isolatedDockerConfig = Join-Path `
                                $env:WORKSPACE ".docker-jenkins-$env:BUILD_NUMBER"

                            New-Item -ItemType Directory -Force `
                                -Path $isolatedDockerConfig | Out-Null

                            $env:DOCKER_CONFIG = $isolatedDockerConfig

                            $configPath = Join-Path `
                                $isolatedDockerConfig 'config.json'

                            try {
                                '{}' | Set-Content `
                                    -Path $configPath -Encoding ASCII

                                Write-Output "========================================"
                                Write-Output "LOGIN DOCKER HUB"
                                Write-Output "Username: $loginUser"
                                Write-Output "========================================"

                                # Login Docker Hub
                                $token | & $dockerExe login `
                                    --username $loginUser `
                                    --password-stdin

                                if ($LASTEXITCODE -ne 0) {
                                    throw "Docker login gagal. Periksa Jenkins Credentials."
                                }

                                Write-Output "Login Docker Hub berhasil."

                                # Daftar tag image
                                $tags = @(
                                    "$($env:IMAGE_NAME):$($env:BUILD_NUMBER)",
                                    "$($env:IMAGE_NAME):$($env:SHORT_SHA)",
                                    "$($env:IMAGE_NAME):$($env:TAG_LATEST)"
                                )

                                foreach ($tag in $tags) {

                                    Write-Output "========================================"
                                    Write-Output "Push image: $tag"
                                    Write-Output "========================================"

                                    & $dockerExe push $tag

                                    if ($LASTEXITCODE -ne 0) {
                                        throw "Push image gagal: $tag"
                                    }
                                }

                                Write-Output "Semua image berhasil di-push."

                            }
                            finally {

                                # Membersihkan sesi Docker Jenkins
                                & $dockerExe logout 2>$null | Out-Null

                                if (Test-Path $isolatedDockerConfig) {
                                    Remove-Item -Recurse -Force `
                                        $isolatedDockerConfig `
                                        -ErrorAction SilentlyContinue
                                }
                            }
                        '''
                    }
                }
            }
        }

        // =========================================
        // 5. DEPLOY
        // =========================================
        stage('Deploy') {
            steps {
                bat '''
                    @echo off
                    set "PATH=%DOCKER_BIN%;%PATH%"
                    set "IMAGE_TAG=%BUILD_NUMBER%"

                    echo ========================================
                    echo DEPLOY DOCKER COMPOSE
                    echo ========================================

                    "%DOCKER_BIN%\\docker.exe" compose version

                    if errorlevel 1 (
                        echo Docker Compose tidak tersedia!
                        exit /b 1
                    )

                    echo Pull image terbaru...

                    "%DOCKER_BIN%\\docker.exe" compose -f "%COMPOSE_FILE%" pull app

                    if errorlevel 1 (
                        echo Pull image gagal!
                        exit /b 1
                    )

                    echo Menjalankan container...

                    "%DOCKER_BIN%\\docker.exe" compose -f "%COMPOSE_FILE%" up -d --no-build --remove-orphans

                    if errorlevel 1 (
                        echo Deploy container gagal!
                        exit /b 1
                    )

                    echo Menunggu container siap...

                    powershell -NoProfile -Command "Start-Sleep -Seconds 8"

                    echo Membersihkan cache Laravel...

                    "%DOCKER_BIN%\\docker.exe" exec pendekin-app php artisan optimize:clear

                    if errorlevel 1 (
                        echo Optimize clear gagal!
                        exit /b 1
                    )

                    "%DOCKER_BIN%\\docker.exe" exec pendekin-app php artisan cache:clear

                    if errorlevel 1 (
                        echo Cache clear gagal!
                        exit /b 1
                    )

                    echo Deploy berhasil.
                '''
            }
        }

        // =========================================
        // 6. SMOKE TEST
        // =========================================
        stage('Smoke Test') {
            steps {
                powershell '''
                    $ErrorActionPreference = 'Stop'

                    Write-Output "========================================"
                    Write-Output "SMOKE TEST"
                    Write-Output "========================================"

                    # Test endpoint health
                    $healthResponse = Invoke-WebRequest `
                        -Uri "$($env:APP_URL)/health" `
                        -UseBasicParsing

                    $health = [int]$healthResponse.StatusCode

                    Write-Output "Status /health: $health"

                    if ($health -ne 200) {
                        throw "Health check gagal!"
                    }

                    # Test redirect URL
                    $redirectCode = & curl.exe -s -o NUL -w "%{http_code}" `
                        --max-redirs 0 `
                        "$($env:APP_URL)/$($env:SAMPLE_CODE)"

                    Write-Output "Status redirect: $redirectCode"

                    if ($redirectCode -ne "302") {
                        throw "Redirect gagal!"
                    }

                    Write-Output "Smoke Test berhasil."
                '''
            }
        }
    }

    // =========================================
    // POST BUILD
    // =========================================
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
