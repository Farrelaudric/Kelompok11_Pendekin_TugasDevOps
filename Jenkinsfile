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
        DEPLOY_ENV_CREDENTIALS   = 'pendekin-env-file'

        DOCKER_BIN               = 'C:/Users/farrelaudric/AppData/Local/Programs/DockerDesktop/resources/bin'

        COMPOSE_FILE             = 'compose.yaml'
        COMPOSE_PROJECT_NAME     = 'pendekin'

        // Nonaktifkan BuildKit agar tidak gagal karena buildx di service Jenkins
        DOCKER_BUILDKIT          = '0'
        COMPOSE_DOCKER_CLI_BUILD = '0'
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
                    set "DOCKER_BUILDKIT=0"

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
                    set "DOCKER_BUILDKIT=0"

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
                        bat '''
                            @echo off
                            set "PATH=%DOCKER_BIN%;%PATH%"
                            set "DOCKER_CONFIG=%WORKSPACE%\\.docker-jenkins-%BUILD_NUMBER%"

                            if not exist "%DOCKER_CONFIG%" mkdir "%DOCKER_CONFIG%"
                            echo {}>"%DOCKER_CONFIG%\\config.json"

                            if "%DOCKER_USER%"=="" (
                                echo Username Docker Hub kosong!
                                rmdir /s /q "%DOCKER_CONFIG%" 2>nul
                                exit /b 1
                            )

                            if "%DOCKER_PASS%"=="" (
                                echo Docker Hub token kosong!
                                rmdir /s /q "%DOCKER_CONFIG%" 2>nul
                                exit /b 1
                            )

                            echo ========================================
                            echo LOGIN DOCKER HUB
                            echo Username: %DOCKER_USER%
                            echo ========================================

                            echo %DOCKER_PASS%| "%DOCKER_BIN%\\docker.exe" login -u "%DOCKER_USER%" --password-stdin

                            if errorlevel 1 (
                                echo Docker login gagal. Periksa Jenkins Credentials.
                                "%DOCKER_BIN%\\docker.exe" logout >nul 2>nul
                                rmdir /s /q "%DOCKER_CONFIG%" 2>nul
                                exit /b 1
                            )

                            echo Login Docker Hub berhasil.

                            for %%T in (%BUILD_NUMBER% %SHORT_SHA% %TAG_LATEST%) do (
                                echo ========================================
                                echo Push image: %IMAGE_NAME%:%%T
                                echo ========================================
                                "%DOCKER_BIN%\\docker.exe" push %IMAGE_NAME%:%%T
                                if errorlevel 1 (
                                    echo Push image gagal: %IMAGE_NAME%:%%T
                                    "%DOCKER_BIN%\\docker.exe" logout >nul 2>nul
                                    rmdir /s /q "%DOCKER_CONFIG%" 2>nul
                                    exit /b 1
                                )
                            )

                            "%DOCKER_BIN%\\docker.exe" logout >nul 2>nul
                            rmdir /s /q "%DOCKER_CONFIG%" 2>nul
                            echo Semua image berhasil di-push.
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
                script {
                    withCredentials([
                        file(
                            credentialsId: env.DEPLOY_ENV_CREDENTIALS,
                            variable: 'ENV_FILE'
                        )
                    ]) {
                        bat '''
                            @echo off
                            set "PATH=%DOCKER_BIN%;%PATH%"
                            set "COMPOSE_EXE=%DOCKER_BIN%\\docker-compose.exe"
                            set "IMAGE_TAG=%BUILD_NUMBER%"
                            set "COMPOSE_DOCKER_CLI_BUILD=0"

                            echo ========================================
                            echo DEPLOY DOCKER COMPOSE
                            echo ========================================

                            REM Hentikan php.exe Laragon jika sedang menahan port 8000
                            powershell -NoProfile -Command "Get-Process -Name 'php' -ErrorAction SilentlyContinue | Where-Object { $_.Path -like '*laragon*' } | Stop-Process -Force" 2>nul

                            if not exist "%COMPOSE_EXE%" (
                                echo docker-compose.exe tidak ditemukan di %COMPOSE_EXE%!
                                exit /b 1
                            )

                            "%COMPOSE_EXE%" version
                            if errorlevel 1 (
                                echo Docker Compose tidak tersedia!
                                exit /b 1
                            )

                            if not exist "%ENV_FILE%" (
                                echo File secret .env tidak ditemukan!
                                exit /b 1
                            )

                            cd /d "%WORKSPACE%"
                            copy /Y "%ENV_FILE%" "%WORKSPACE%\\.env" >nul

                            if not exist "%WORKSPACE%\\.env" (
                                echo .env TIDAK ADA di workspace!
                                exit /b 1
                            )

                            findstr /B /C:"APP_KEY=" /C:"DB_PASSWORD=" /C:"MYSQL_ROOT_PASSWORD=" "%WORKSPACE%\\.env" >nul && echo Key ditemukan di .env || echo Key TIDAK ditemukan di .env!

                            echo Pull image terbaru...

                            "%COMPOSE_EXE%" --env-file "%WORKSPACE%\\.env" -p "%COMPOSE_PROJECT_NAME%" -f "%COMPOSE_FILE%" pull app

                            if errorlevel 1 (
                                echo Pull image gagal!
                                del /F /Q "%WORKSPACE%\\.env" 2>nul
                                exit /b 1
                            )

                            echo Membersihkan container lama yang bentrok (jika ada)...

                            for %%C in (pendekin-app pendekin-db pendekin-redis) do (
                                "%DOCKER_BIN%\\docker.exe" rm -f %%C >nul 2>nul
                            )

                            echo Menjalankan container...

                            "%COMPOSE_EXE%" --env-file "%WORKSPACE%\\.env" -p "%COMPOSE_PROJECT_NAME%" -f "%COMPOSE_FILE%" up -d --no-build --remove-orphans

                            if errorlevel 1 (
                                echo Deploy container gagal!
                                del /F /Q "%WORKSPACE%\\.env" 2>nul
                                exit /b 1
                            )

                            del /F /Q "%WORKSPACE%\\.env" 2>nul

                            echo Menunggu MySQL siap menerima koneksi...

                            powershell -NoProfile -Command "$ok=$false; for($i=1;$i -le 30;$i++){ docker exec pendekin-db mysqladmin ping -h 127.0.0.1 --silent 2>$null; if($LASTEXITCODE -eq 0){ $ok=$true; break }; Start-Sleep -Seconds 2 }; if(-not $ok){ exit 1 }"
                            if errorlevel 1 (
                                echo MySQL pendekin-db tidak siap!
                                exit /b 1
                            )

                            echo Menunggu container app siap...
                            powershell -NoProfile -Command "Start-Sleep -Seconds 5"

                            echo Membersihkan cache Laravel...
                            "%DOCKER_BIN%\\docker.exe" exec pendekin-app php artisan optimize:clear
                            if errorlevel 1 (
                                echo Optimize clear gagal!
                                exit /b 1
                            )

                            echo Menjalankan migrasi database...
                            "%DOCKER_BIN%\\docker.exe" exec pendekin-app php artisan migrate --force
                            if errorlevel 1 (
                                echo Migrate gagal!
                                exit /b 1
                            )

                            echo Menjalankan seeder idempotent...
                            "%DOCKER_BIN%\\docker.exe" exec pendekin-app php artisan db:seed --force
                            if errorlevel 1 (
                                echo Seed gagal!
                                exit /b 1
                            )

                            echo Caching konfigurasi Laravel...
                            "%DOCKER_BIN%\\docker.exe" exec pendekin-app php artisan config:cache
                            if errorlevel 1 (
                                echo Config cache gagal!
                                exit /b 1
                            )

                            echo Deploy berhasil.
                        '''
                    }
                }
            }
        }

        // =========================================
        // 6. SMOKE TEST
        // =========================================
        stage('Smoke Test') {
            steps {
                powershell '''
                    $ErrorActionPreference = 'Stop'
                    [Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12

                    Write-Output "========================================"
                    Write-Output "SMOKE TEST"
                    Write-Output "========================================"

                    $baseUrl     = $env:APP_URL.TrimEnd('/')
                    $healthUrl   = "$baseUrl/health"
                    $redirectUrl = "$baseUrl/$($env:SAMPLE_CODE)"

                    $maxRetries  = 20
                    $delaySec    = 3

                    # 1. Cek /health dengan retry
                    $healthOk = $false
                    for ($i = 1; $i -le $maxRetries; $i++) {
                        try {
                            $healthResponse = Invoke-WebRequest `
                                -Uri $healthUrl `
                                -UseBasicParsing `
                                -TimeoutSec 10

                            $health = [int]$healthResponse.StatusCode
                            Write-Output "Percobaan $i/$maxRetries - Status /health: $health"

                            if ($health -eq 200) {
                                $healthOk = $true
                                break
                            }
                        } catch {
                            Write-Output "Percobaan $i/$maxRetries - /health belum siap: $($_.Exception.Message)"
                        }

                        if ($i -lt $maxRetries) {
                            Start-Sleep -Seconds $delaySec
                        }
                    }

                    if (-not $healthOk) {
                        throw "Health check gagal setelah $maxRetries percobaan!"
                    }

                    # 2. Cek redirect dengan retry
                    $redirectOk = $false
                    for ($i = 1; $i -le $maxRetries; $i++) {
                        $redirectCode = (& curl.exe -s -o NUL -w "%{http_code}" `
                            --noproxy "*" `
                            --max-redirs 0 `
                            --max-time 10 `
                            $redirectUrl).Trim()

                        Write-Output "Percobaan $i/$maxRetries - Status redirect: $redirectCode"

                        if ($redirectCode -eq "302") {
                            $redirectOk = $true
                            break
                        }

                        if ($i -lt $maxRetries) {
                            Start-Sleep -Seconds $delaySec
                        }
                    }

                    if (-not $redirectOk) {
                        throw "Redirect gagal setelah $maxRetries percobaan!"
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

                        if exist "%WORKSPACE%\\.env" del /F /Q "%WORKSPACE%\\.env" >nul 2>nul
                        "%DOCKER_BIN%\\docker.exe" rmi pendekin:tester-%BUILD_NUMBER% >nul 2>nul

                        exit /b 0
                    '''

                    cleanWs()
                }
            }
        }
    }
}
