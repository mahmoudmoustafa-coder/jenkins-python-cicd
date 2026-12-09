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
    }

    post {

        success {
            echo 'pipeline completed successfully!'
        }

        failure {
            echo 'Pipeline Failed! Check the logs.'
        }
    }

}

