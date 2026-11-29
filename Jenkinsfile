pipeline {
    agent any

    environment {
        IMAGE_NAME  = 'revanphs710/pendekin'
        TAG_LATEST  = 'latest'
        APP_URL     = 'http://127.0.0.1:8000'
        SAMPLE_CODE = 'ready245'
        DOCKER_BIN  = 'C:\\Program Files\\Docker\\Docker\\resources\\bin'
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

                    echo ========================================
                    echo TEST
                    echo ========================================

                    echo Menjalankan pengujian Docker stage tester...

                    docker build --target tester ^
                        -t pendekin:tester-%BUILD_NUMBER% .

                    if %ERRORLEVEL% NEQ 0 (
                        echo Test gagal.
                        exit /b 1
                    )

                    echo Test berhasil.
                """
            }
        }

        stage('Build Image') {
            steps {
                bat """
                    set "PATH=%DOCKER_BIN%;%PATH%"

                    echo ========================================
                    echo BUILD IMAGE
                    echo ========================================

                    docker build --target runtime ^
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
                bat """
                    set "PATH=%DOCKER_BIN%;%PATH%"

                    echo ========================================
                    echo PUSH IMAGE KE DOCKER HUB
                    echo ========================================

                    echo Mengecek Docker...
                    docker info

                    if %ERRORLEVEL% NEQ 0 (
                        echo Docker tidak dapat diakses.
                        exit /b 1
                    )

                    echo.
                    echo Push image: %IMAGE_NAME%:%BUILD_NUMBER%

                    docker push %IMAGE_NAME%:%BUILD_NUMBER%

                    if %ERRORLEVEL% NEQ 0 (
                        echo Push tag version gagal.
                        exit /b 1
                    )

                    echo.
                    echo Push image: %IMAGE_NAME%:%TAG_LATEST%

                    docker push %IMAGE_NAME%:%TAG_LATEST%

                    if %ERRORLEVEL% NEQ 0 (
                        echo Push tag latest gagal.
                        exit /b 1
                    )

                    echo.
                    echo ========================================
                    echo Docker Hub push berhasil.
                    echo ========================================
                """
            }
        }

        stage('Deploy') {
            steps {
                bat """
                    set "PATH=%DOCKER_BIN%;%PATH%"

                    echo ========================================
                    echo DEPLOY DOCKER COMPOSE
                    echo ========================================

                    docker compose -f compose.yaml up -d --build --remove-orphans

                    if %ERRORLEVEL% NEQ 0 (
                        echo Deploy gagal.
                        exit /b 1
                    )

                    echo.
                    echo Membersihkan Laravel cache...

                    docker exec pendekin-app php artisan optimize:clear

                    if %ERRORLEVEL% NEQ 0 (
                        echo Pembersihan Laravel cache gagal.
                        exit /b 1
                    )

                    echo.
                    echo Membersihkan application cache...

                    docker exec pendekin-app php artisan cache:clear

                    if %ERRORLEVEL% NEQ 0 (
                        echo Cache application gagal dibersihkan.
                        exit /b 1
                    )

                    echo.
                    echo Restart application container...

                    docker restart pendekin-app

                    if %ERRORLEVEL% NEQ 0 (
                        echo Restart container gagal.
                        exit /b 1
                    )

                    echo.
                    echo Menunggu application container...

                    powershell -Command "Start-Sleep -Seconds 5"

                    if %ERRORLEVEL% NEQ 0 (
                        echo Gagal menunggu application container.
                        exit /b 1
                    )

                    echo.
                    echo ========================================
                    echo Deploy berhasil.
                    echo ========================================
                """
            }
        }

        stage('Smoke Test') {
            steps {
                powershell """
                    Write-Output "========================================"
                    Write-Output "SMOKE TEST"
                    Write-Output "========================================"

                    Write-Output "Memeriksa endpoint /health..."

                    try {
                        \$healthResponse = Invoke-WebRequest `
                            -Uri "${APP_URL}/health" `
                            -UseBasicParsing `
                            -ErrorAction Stop

                        \$health = \$healthResponse.StatusCode
                    }
                    catch {
                        Write-Error "Endpoint /health tidak dapat diakses."
                        exit 1
                    }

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
                            -UseBasicParsing `
                            -ErrorAction Stop

                        \$code = \$resp.StatusCode
                    }
                    catch [System.Net.WebException] {
                        if (\$_.Exception.Response) {
                            \$code = [int]\$_.Exception.Response.StatusCode
                        }
                        else {
                            Write-Error "Redirect test gagal."
                            exit 1
                        }
                    }

                    Write-Output "Status /${SAMPLE_CODE}: \$code"

                    if (\$code -ne 302) {
                        Write-Error "Redirect test gagal."
                        exit 1
                    }

                    Write-Output "========================================"
                    Write-Output "Smoke Test berhasil."
                    Write-Output "========================================"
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

            echo "Image: ${env.IMAGE_NAME}:${env.BUILD_NUMBER}"
            echo "Image: ${env.IMAGE_NAME}:${env.TAG_LATEST}"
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

                docker rmi pendekin:tester-%BUILD_NUMBER% 2>nul
                exit /b 0
            """

            cleanWs()
        }
    }
}
