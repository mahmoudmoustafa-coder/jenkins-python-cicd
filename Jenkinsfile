pipeline {

    agent any

    options {
        skipDefaultCheckout(true)
    }

    stages {

        stage('Checkout') {

            steps {

                checkout scm

                echo 'Repository checked out successfully'

                sh 'git rev-parse --short HEAD'
            }
        }

        stage('Install Dependencies') {

            steps {

                sh '''
                    echo "Python Version:"
                    python3 --version

                    echo "Creating Virtual Environment..."

                    python3 -m venv .venv

                    echo "Installing Dependencies..."

                    .venv/bin/python -m pip install --upgrade pip

                    .venv/bin/python -m pip install -r requirements.txt
                '''
            }
        }

        stage ('Generate Build Files...') {
            steps {
                sh '''
                    set -eu

                    echo "Generatre SSL certificates..."
                    bash ./generate-ssl-certs.sh

                    echo "Generate Build Information..."
                    bash ./generate-build-info.sh

                    echo "Checking Generated Files..."
                    ls -l build-info.json server.crt server.key

                    echo "Build Information:"
                    cat build-info.json

                    echo "SSL Certificate information:"
                    openssl x509 -in server.crt -noout -subject -dates
                
                '''
            }
        }

        stage ('Run Tests') {
            steps {
                sh '''
                    echo "Running Automated Tests..."
                    .venv/bin/python -m pytest -v
                
                '''
            }
        }

        stage ('Build Docker Image') {
            steps {
                sh '''

                    set -eu

                    IMAGE_NAME="flask-app-example"
                    IMAGE_TAG="build-${BUILD_NUMBER}"
                    
                    echo "Building Docker Image..."

                    docker build -t "${IMAGE_NAME}:${IMAGE_TAG}" .

                    echo "Verifying Docker Image..."

                    docker image inspect "${IMAGE_NAME}:${IMAGE_TAG}" \
                        --format='Image ID: {{.Id}}'

                    docker images "${IMAGE_NAME}:${IMAGE_TAG}"

                '''
            }
        }

        stage ('Run Container & Smoke Test') {
            steps {
                sh '''

                    set -eu

                    IMAGE_NAME="flask-app-example"
                    IMAGE_TAG="build-${BUILD_NUMBER}"
                    CONTAINER_NAME="flask-app-${BUILD_NUMBER}"

                    cleanup() {
                        echo "Removing Test Container..."
                        docker rm -f "$CONTAINER_NAME" >/dev/null 2>&1 || true         
                    }

                    trap cleanup EXIT

                    echo "Starting Docker Container..."

                    docker run -d --name "$CONTAINER_NAME" \
                        "$IMAGE_NAME:$IMAGE_TAG"
                    
                    cleanup() {
                        echo "Removing Test Container..."
                        docker rm -f "$CONTAINER_NAME" >/dev/null 2>&1 || true         
                    }

                    echo "Waiting For Application..."

                    for attempt in $(seq 1 15); do
                        if docker exec "$CONTAINER_NAME" \
                            curl -fsS http://127.0.0.1:8080/ >/dev/null 2>&1; then

                            echo "Application is responding!"
                            break
                        fi

                        if [ "$attempt" -eq 15 ]; then
                            echo "Application Failed to start!"
                            docker logs "$CONTAINER_NAME"
                            exit 1
                        fi

                        sleep 2
                    done

                    echo "Testing Build Info Endpoint..."
                    docker exec "$CONTAINER_NAME" \
                        curl -fsS http://127.0.0.1:8080/build-info
                    
                    echo
                    echo "Smoke Test Passed!"
                
                '''
            }
        }
    }

    post {

        success {
            echo 'Pipeline completed successfully!'
        }

        failure {
            echo 'Pipeline failed! Check the logs.'
        }
    }
}