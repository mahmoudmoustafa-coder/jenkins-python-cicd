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

        stage ('Run Tests') {
            steps {
                sh '''
                    echo "Running Automated Tests..."
                    .venv/bin/python -m pytest -v
                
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