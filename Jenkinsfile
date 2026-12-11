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