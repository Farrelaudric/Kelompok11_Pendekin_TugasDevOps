pipeline {
    agent any

    environment {
        IMAGE_NAME           = 'pradityareydava/pendekin'
        TAG_LATEST           = 'latest'
        APP_URL              = 'http://127.0.0.1:8000'
        SAMPLE_CODE          = 'ready245'
        REGISTRY_CREDENTIALS = 'dockerhub-credentials'
        DOCKER_BIN           = 'C:\\Users\\HP\\AppData\\Local\\Programs\\DockerDesktop\\resources\\bin'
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
                    withCredentials([usernamePassword(credentialsId: "${REGISTRY_CREDENTIALS}", usernameVariable: 'DOCKER_USER', passwordVariable: 'DOCKER_PASS')]) {
                        powershell """
                            \$password = \$env:DOCKER_PASS | ConvertTo-SecureString -AsPlainText -Force
                            \$creds = New-Object System.Management.Automation.PSCredential(\$env:DOCKER_USER, \$password)
                            & "${env.DOCKER_BIN}\\docker.exe" login -u \$creds.UserName -p \$env:DOCKER_PASS
                        """
                    }
                }

                bat """
                    set "PATH=%DOCKER_BIN%;%PATH%"

                    echo ========================================
                    echo PUSH IMAGE KE DOCKER HUB
                    echo ========================================

                    echo Mengecek Docker...
                    "%DOCKER_BIN%\\docker.exe" info

                    if %ERRORLEVEL% NEQ 0 (
                        echo Docker tidak dapat diakses.
                        exit /b 1
                    )

                    echo.
                    echo Push image: %IMAGE_NAME%:%BUILD_NUMBER%

                    "%DOCKER_BIN%\\docker.exe" push %IMAGE_NAME%:%BUILD_NUMBER%

                    if %ERRORLEVEL% NEQ 0 (
                        echo Push tag version gagal.
                        exit /b 1
                    )

                    echo.
                    echo Push image: %IMAGE_NAME%:%TAG_LATEST%

                    "%DOCKER_BIN%\\docker.exe" push %IMAGE_NAME%:%TAG_LATEST%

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
                    set "COMPOSE_EXE=%DOCKER_BIN%\\docker-compose.exe"

                    echo ========================================
                    echo DEPLOY DOCKER COMPOSE
                    echo ========================================

                    "%DOCKER_BIN%\\docker.exe" compose version >nul 2>nul
                    if %ERRORLEVEL% EQU 0 (
                        "%DOCKER_BIN%\\docker.exe" compose -f compose.yaml up -d --build --remove-orphans
                    ) else if exist "%COMPOSE_EXE%" (
                        "%COMPOSE_EXE%" -f compose.yaml up -d --build --remove-orphans
                    ) else (
                        echo Docker Compose tidak ditemukan di %DOCKER_BIN% maupun plugin docker.exe.
                        exit /b 1
                    )

                    if %ERRORLEVEL% NEQ 0 (
                        echo Deploy gagal.
                        exit /b 1
                    )

                    echo.
                    echo Membersihkan Laravel cache...

                    "%DOCKER_BIN%\\docker.exe" exec pendekin-app php artisan optimize:clear

                    if %ERRORLEVEL% NEQ 0 (
                        echo Pembersihan Laravel cache gagal.
                        exit /b 1
                    )

                    echo.
                    echo Membersihkan application cache...

                    "%DOCKER_BIN%\\docker.exe" exec pendekin-app php artisan cache:clear

                    if %ERRORLEVEL% NEQ 0 (
                        echo Cache application gagal dibersihkan.
                        exit /b 1
                    )

                    echo.
                    echo Restart application container...

                    "%DOCKER_BIN%\\docker.exe" restart pendekin-app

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

                    \$redirectCode = & curl.exe `
                        -s `
                        -o NUL `
                        -w "%{http_code}" `
                        --max-redirs 0 `
                        "${APP_URL}/${SAMPLE_CODE}"

                    Write-Output "Status /${SAMPLE_CODE}: \$redirectCode"

                    if (\$redirectCode -ne "302") {
                        Write-Error "Redirect test gagal. Status yang diterima: \$redirectCode"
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

                "%DOCKER_BIN%\\docker.exe" rmi pendekin:tester-%BUILD_NUMBER% 2>nul
                exit /b 0
            """

            cleanWs()
        }
    }
}
