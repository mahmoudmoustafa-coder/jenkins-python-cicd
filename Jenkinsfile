pipeline {

    agent any

    options {
        skipDefaultCheckout(true)
        disableConcurrentBuilds()
        buildDiscarder(logRotator(numToKeepStr: '10'))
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

        stage ('Generate Build Info...') {
            steps {
                sh '''
                    set -eu

                    echo "Removing Old TLS Artifacts..."
                    rm -f server.crt server.key

                    echo "Generating Build Information..."
                    bash ./generate-build-info.sh

                    echo "Checking Generated File..."
                    test -s build-info.json

                    echo "Build Information:"
                    cat build-info.json

                '''
            }
        }

        stage ('Run Tests') {
            steps {
                script {
                    def testStatus = sh(
                        script: '''

                        set -eu

                        echo "Running Automated Tests..."

                        mkdir -p reports

                        .venv/bin/python -m pytest -v \
                            --junitxml=reports/pytest.xml

                        ''',
                        returnStatus: true
                    )

                    junit testResults: 'reports/pytest.xml',
                        allowEmptyResults: false

                    if (testStatus != 0) {
                        error('Automated Tests Failed!')
                    }

                }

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

                    echo "Checking Image Security..."

                    docker run --rm --entrypoint /bin/bash \
                        "${IMAGE_NAME}:${IMAGE_TAG}" \
                        -c 'test ! -e /app/server.key && test ! -e /app/server.crt'

                    echo "TLS Certificate and Private Key are not included in the image!"
                    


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

                    
                    echo "Testing Readiness Probe...."

                    docker exec "$CONTAINER_NAME" \
                        curl -fsS http://127.0.0.1:8080/probe/ready

                    echo 

                    echo "Testing Liveness Probe...."

                    docker exec "$CONTAINER_NAME" \
                        curl -fsS http://127.0.0.1:8080/probe/live

                    echo 
                    
                    echo
                    echo "Smoke Test Passed!"
                
                '''
            }
        }

        stage ('Push To Docker Hub') {
            steps {
                withCredentials([usernamePassword(
                    credentialsId: 'dockerhub-credentials',
                    usernameVariable: 'DOCKERHUB_USERNAME',
                    passwordVariable: 'DOCKERHUB_TOKEN'
                )]) {

                    sh '''
                        set -eu
                        set +x

                        IMAGE_NAME="flask-app-example"
                        IMAGE_TAG="build-${BUILD_NUMBER}"

                        HUB_IMAGE="${DOCKERHUB_USERNAME}/jenkins-python-cicd"

                        echo "Tagging Image for Docker Hub..."

                        docker tag "${IMAGE_NAME}:${IMAGE_TAG}" \
                            "${HUB_IMAGE}:${IMAGE_TAG}"

                        docker tag "${IMAGE_NAME}:${IMAGE_TAG}" \
                            "${HUB_IMAGE}:latest"

                        echo "Preparing Temporary Docker Credentials..."

                        umask 077
                        export DOCKER_CONFIG="$(mktemp -d)"

                        cleanup_docker_auth() {
                            docker logout >/dev/null 2>&1 || true
                            rm -rf "$DOCKER_CONFIG"
                        }

                        trap cleanup_docker_auth EXIT

                        printf '%s' "$DOCKERHUB_TOKEN" | \
                            docker login \
                            --username "$DOCKERHUB_USERNAME" \
                            --password-stdin

                        
                        echo "Pushing Versioned Image..."

                        docker push  "${HUB_IMAGE}:${IMAGE_TAG}"

                        echo "Pushing Latest Image..."

                        docker push "${HUB_IMAGE}:latest"

                        echo "Image Pushed Successfully!"
                        
                    
                    '''
                }
            }
        }

        stage('Pull & Candidate Test') {

            steps {

                withCredentials([usernamePassword(
                    credentialsId: 'dockerhub-credentials',
                    usernameVariable: 'DOCKERHUB_USERNAME',
                    passwordVariable: 'DOCKERHUB_TOKEN'
                )]) {

                    sh '''
                        set -eu
                        set +x

                        IMAGE_TAG="build-${BUILD_NUMBER}"
                        HUB_IMAGE="${DOCKERHUB_USERNAME}/jenkins-python-cicd"

                        CANDIDATE_NAME="jenkins-python-cicd-candidate"
                        CANDIDATE_PORT="8082"

                        echo "Preparing Temporary Docker Credentials..."

                        umask 077
                        export DOCKER_CONFIG="$(mktemp -d)"

                        cleanup() {
                            echo "Cleaning Up Candidate Container..."

                            docker rm -f "$CANDIDATE_NAME" >/dev/null 2>&1 || true

                            docker logout >/dev/null 2>&1 || true

                            rm -rf "$DOCKER_CONFIG"
                        }

                        trap cleanup EXIT

                        echo "Logging in to Docker hub..."

                        printf '%s' "$DOCKERHUB_TOKEN" | \
                            docker login \
                            --username "$DOCKERHUB_USERNAME" \
                            --password-stdin

                        echo "Pulling Docker Image..."

                        docker pull "${HUB_IMAGE}:${IMAGE_TAG}"

                        echo "Starting Candidate container...."

                        docker rm -f "$CANDIDATE_NAME" >/dev/null 2>&1 || true

                        docker run -d \
                            --name "$CANDIDATE_NAME" \
                            --restart no \
                            -p "${CANDIDATE_PORT}:8080" \
                            "${HUB_IMAGE}:${IMAGE_TAG}"

                        echo "Waiting for candidate application..."

                        for attempt in $(seq 1 15); do

                            if curl -fsS \
                                "http://127.0.0.1:${CANDIDATE_PORT}/" \
                                >/dev/null 2>&1; then

                                echo "Candidate Application is responding!"
                                break
                            fi

                            if [ "$attempt" -eq 15 ]; then

                                echo "Candidate Application Failed!"

                                docker logs "$CANDIDATE_NAME"

                                exit 1
                            fi

                            sleep 2
                        done


                        echo "Testing Application Endpoints..."

                        for endpoint in \
                            "/" \
                            "/build-info" \
                            "/probe/ready" \
                            "/probe/live"
                        do

                            echo "Testing ${endpoint}..."

                            curl -fsS \
                                "http://127.0.0.1:${CANDIDATE_PORT}${endpoint}"

                            echo
                        done

                        echo "Candidate Test Passed!"


                    '''
                }
            }
        }

        stage('Deploy To Ubuntu') {
            steps {
                sh '''

                    set -eu

                    IMAGE="mahmoudelelfat/jenkins-python-cicd:build-${BUILD_NUMBER}"

                    CONTAINER_NAME="jenkins-python-cicd-app"

                    HOST_PORT="8081"
                    CONTAINER_PORT="8080"

                    OLD_IMAGE=""

                    echo "Checking Docker Image..."

                    docker image inspect "$IMAGE" >/dev/null

                    echo "Checking Existing Deployment..."

                    if docker container inspect "$CONTAINER_NAME" >/dev/null 2>&1; then

                        OLD_IMAGE=$(docker inspect \
                            --format='{{.Config.Image}}' "$CONTAINER_NAME")

                        echo "Previous Image: $OLD_IMAGE"
                    
                    else

                        echo "No previous Deployment found."
                    
                    fi

                    if [ -n "$OLD_IMAGE" ]; then

                        echo "Preserving Previous Image For Rollback..."

                        docker image inspect "$OLD_IMAGE" >/dev/null

                        docker tag "$OLD_IMAGE" \
                            "mahmoudelelfat/jenkins-python-cicd:rollback"

                    fi

                    rollback_deployment() {

                        DEPLOY_STATUS=$? 

                        trap - EXIT

                        if [ "$DEPLOY_STATUS" -ne 0 ]; then

                            echo "Deployment Failed!"
                            echo "Starting Rollback..."

                            docker rm -f "$CONTAINER_NAME" >/dev/null 2>&1 || true

                            if [ -n "$OLD_IMAGE" ]; then

                                echo "Restoring Previous Version..."

                                docker run -d \
                                    --restart unless-stopped \
                                    --name "$CONTAINER_NAME" \
                                    -p "127.0.0.1:${HOST_PORT}:${CONTAINER_PORT}" \
                                    "$OLD_IMAGE" || true
                            
                            else

                                echo "NO previous version Available"
                            
                            fi
                         
                        fi

                        exit "$DEPLOY_STATUS"

                    }

                    trap rollback_deployment EXIT

                    if [ -n "$OLD_IMAGE" ]; then

                        echo "Removing Previous Container..."

                        docker rm -f "$CONTAINER_NAME"

                    fi

                    echo "Deploying New Application..."

                    docker run -d \
                        --restart unless-stopped \
                        --name "$CONTAINER_NAME" \
                        -p "127.0.0.1:${HOST_PORT}:${CONTAINER_PORT}" \
                        "$IMAGE"

                    echo "Waiting For Application..."

                    for attempt in $(seq 1 15); do

                        if docker exec "$CONTAINER_NAME" \
                            curl -fsS http://127.0.0.1:8080/ >/dev/null 2>&1; then

                            echo "Application Started Successfully!"
                            break
                        fi

                        if [ "$attempt" -eq 15 ]; then

                            echo "Application Failed to start!"

                            docker logs "$CONTAINER_NAME"

                            exit 1
                        
                        fi

                        sleep 2
                    done

                    echo "Checking Application Endpoints..."

                    echo "Testing Home Endpoints"

                    docker exec "$CONTAINER_NAME" \
                        curl -fsS http://127.0.0.1:8080/

                    echo

                    echo "Testing Build Info..."

                    docker exec "$CONTAINER_NAME" \
                        curl -fsS http://127.0.0.1:8080/build-info

                    echo 

                    echo "Testing Readiness probe..."

                    docker exec "$CONTAINER_NAME" \
                        curl -fsS http://127.0.0.1:8080/probe/ready
                    
                    echo 

                    echo "Testing Liveness Probe..."

                    docker exec "$CONTAINER_NAME" \
                        curl -fsS http://127.0.0.1:8080/probe/live
                    
                    echo 

                    echo "Checking Host Access..."

                    for attempt in $(seq 1 10); do

                        if curl -fsS \
                            "http://127.0.0.1:${HOST_PORT}/" \
                            >/dev/null 2>&1; then
                            
                            echo "Application is reachable from ubuntu Host!"
                            break
                        
                        fi

                        if [ "$attempt" -eq 10 ]; then

                            echo "Application is not reachable throught host port!"

                            exit 1
                        
                        fi

                        sleep 1
                    
                    done

                    echo "Testing Host Build Info..."

                    curl -fsS "http://127.0.0.1:${HOST_PORT}/build-info"

                    echo


                    echo "Checking Published Port...."

                    docker port "$CONTAINER_NAME" 8080/tcp

                    echo "Deployment Completed Successfully!"

                    trap - EXIT

                '''
            }
        }

        stage('Cleanup Old Docker Images') {
            steps {

                sh '''

                    set -eu

                    HUB_IMAGE="mahmoudelelfat/jenkins-python-cicd"
                    LOCAL_IMAGE="flask-app-example"

                    CURRENT_IMAGE="${HUB_IMAGE}:build-${BUILD_NUMBER}"
                    ROLLBACK_IMAGE="${HUB_IMAGE}:rollback"

                    CONTAINER_NAME="jenkins-python-cicd-app"

                    echo "Verifying Current Deployment..."

                    RUNNING_IMAGE_ID=$(docker inspect \
                        --format='{{.Image}}' "$CONTAINER_NAME")

                    CURRENT_IMAGE_ID=$(docker image inspect \
                        --format='{{.Id}}' "$CURRENT_IMAGE")

                    if [ "$RUNNING_IMAGE_ID" != "$CURRENT_IMAGE_ID" ]; then

                        echo "ERROR: Running Image Does not match current build!"

                        exit 1

                    fi

                    echo "Current Deployment Verified!"

                    ROLLBACK_IMAGE_ID=""

                    if docker image inspect "$ROLLBACK_IMAGE" >/dev/null 2>&1; then

                        ROLLBACK_IMAGE_ID=$(docker image inspect \
                            --format='{{.Id}}' "$ROLLBACK_IMAGE")

                        echo "Rollback image found!"

                    else

                        echo "No Rollback image found."

                    fi

                    echo "Starting Docker Image Cleanup..."

                    for REPOSITORY in "$LOCAL_IMAGE" "$HUB_IMAGE"; do

                        echo "Checking Repository: $REPOSITORY"

                        docker image ls \
                            --format '{{.Repository}}:{{.Tag}}' \
                            "$REPOSITORY" |
                        while IFS= read -r IMAGE_REF; do

                            [ -n "$IMAGE_REF" ] || continue

                            IMAGE_ID=$(docker image inspect \
                                --format='{{.Id}}' "$IMAGE_REF")

                            if [ "$IMAGE_ID" = "$CURRENT_IMAGE_ID" ]; then

                                echo "Keeping Current Image: $IMAGE_REF"

                                continue

                            fi

                            if [ -n "$ROLLBACK_IMAGE_ID" ] && \
                                [ "$IMAGE_ID" = "$ROLLBACK_IMAGE_ID" ]; then

                                echo "Keeping Rollback image: $IMAGE_REF"

                                continue

                            fi

                            echo "Removing Old image tag: $IMAGE_REF"

                            docker image rm "$IMAGE_REF" || \
                                echo "WARNING: Could not Remove $IMAGE_REF"

                        done

                    done

                    echo "Docker Image Cleanup Completed!"

                    echo "Remaining Application Images:"

                    docker images "$LOCAL_IMAGE"

                    docker images "$HUB_IMAGE"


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