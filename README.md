# Jenkins CI/CD Pipeline with Docker

A hands-on DevOps project that automates the Continuous Integration and Continuous Deployment (CI/CD) lifecycle of a Flask application using Jenkins, Docker, GitHub, and Docker Hub.

The project demonstrates automated testing, Docker image building, image publishing, deployment verification, rollback protection, and Docker image cleanup.

**Maintainer:** Mahmoud Elelfat

---

## Project Overview

This project implements an automated CI/CD pipeline using Jenkins Pipeline as Code.

Whenever changes are pushed to the GitHub repository, Jenkins detects them through SCM polling and executes the pipeline.

The pipeline validates the application, builds a Docker image, pushes it to Docker Hub, tests the published image, deploys it to an Ubuntu host, and performs post-deployment cleanup.

The Flask application is used as a sample workload. The main focus of this project is implementing and automating the DevOps workflow.

---

## Architecture

```mermaid
flowchart TD
    A[Developer] -->|Git Push| B[GitHub Repository]
    B -->|SCM Polling| C[Jenkins]

    C --> D[Checkout]
    D --> E[Install Dependencies]
    E --> F[Generate Build Info]
    F --> G[Run Tests with Pytest]
    G --> H[Publish JUnit Test Report]
    H --> I[Build Docker Image]
    I --> J[Image Security Check]
    J --> K[Smoke Test]

    K --> L[Push Image to Docker Hub]
    L --> M[Pull Published Image]
    M --> N[Candidate Testing]
    N --> O[Deploy to Ubuntu]

    O --> P[Deployment Verification]
    P --> Q[Rollback Protection]
    Q --> R[Docker Image Cleanup]
```

---

## CI/CD Pipeline Stages

The Jenkins pipeline contains the following stages:

| Stage | Description |
|---|---|
| Checkout | Retrieves the latest source code from GitHub. |
| Install Dependencies | Creates a Python virtual environment and installs project dependencies. |
| Generate Build Info | Generates build metadata containing the Git commit and branch. |
| Run Tests | Executes automated tests using Pytest and publishes JUnit XML reports inside Jenkins. |
| Build Docker Image | Builds a Docker image tagged with the Jenkins build number. |
| Image Security Check | Verifies that TLS private key and certificate files are not included in the application image. |
| Smoke Test | Starts a temporary container and verifies application endpoints. |
| Push To Docker Hub | Publishes versioned and latest image tags to Docker Hub. |
| Pull & Candidate Test | Pulls the published image and tests it in a separate candidate container. |
| Deploy To Ubuntu | Deploys the new image to the Ubuntu host. |
| Rollback Protection | Preserves the previous image and attempts to restore it if deployment verification fails. |
| Cleanup Old Docker Images | Removes outdated local image tags while preserving the current and rollback images. |

---

## Technologies Used

- **Operating System:** Ubuntu
- **CI/CD:** Jenkins
- **Version Control:** Git and GitHub
- **Containerization:** Docker
- **Container Registry:** Docker Hub
- **Testing:** Pytest
- **Test Reporting:** JUnit XML
- **Scripting:** Bash
- **Pipeline Definition:** Jenkinsfile (Groovy)

---

## Key Features

### 1. Automated CI/CD

Jenkins monitors the GitHub repository through SCM polling.

The configured polling schedule is:

```text
H/5 * * * *
```

Jenkins checks for new commits approximately every five minutes and triggers a build when changes are detected.

### 2. Automated Testing and Reporting

The project uses Pytest to execute automated tests.

JUnit XML reports are generated at:

```text
reports/pytest.xml
```

Jenkins publishes these reports, making test results accessible through the build interface.

### 3. Docker Image Versioning

Each Jenkins build generates a uniquely tagged Docker image:

```text
build-<BUILD_NUMBER>
```

The pipeline also maintains a `latest` tag.

Example:

```text
mahmoudelelfat/jenkins-python-cicd:build-31
mahmoudelelfat/jenkins-python-cicd:latest
```

### 4. Credential Management

Docker Hub credentials are stored in Jenkins Credentials rather than hardcoded in the Jenkinsfile.

The pipeline uses Jenkins credential binding and a temporary Docker authentication configuration.

### 5. Deployment Verification

Before considering a deployment successful, Jenkins checks:

- Application startup.
- Home endpoint.
- Build information endpoint.
- Readiness probe.
- Liveness probe.
- Host accessibility.
- Published Docker port.

### 6. Rollback Protection

Before replacing an existing deployment, Jenkins preserves the previous Docker image using the tag:

```text
mahmoudelelfat/jenkins-python-cicd:rollback
```

If deployment verification fails, the pipeline attempts to restore the previous application image.

### 7. Docker Image Cleanup

After a successful deployment, Jenkins verifies the running image and removes outdated local image tags belonging to this project.

The cleanup process preserves:

- The current deployment image.
- The previous rollback image.
- The latest image tag.
- Other Docker images belonging to unrelated projects.

The cleanup operation affects local Docker image references only. It does not delete images from Docker Hub.

### 8. Build Retention

Jenkins is configured to keep the latest 10 builds:

```groovy
buildDiscarder(logRotator(numToKeepStr: '10'))
```

---

## Application Endpoints

The application exposes the following endpoints:

| Endpoint | Purpose |
|---|---|
| `/` | Application home endpoint |
| `/build-info` | Returns build and Git information |
| `/probe/ready` | Readiness probe |
| `/probe/live` | Liveness probe |

---

## Deployment Configuration

The application is deployed as a Docker container on the Ubuntu host.

| Setting | Value |
|---|---|
| Container Name | `jenkins-python-cicd-app` |
| Container Port | `8080` |
| Host Port | `8081` |
| Host Binding | `127.0.0.1` |
| Restart Policy | `unless-stopped` |

The application is accessible locally at:

```text
http://localhost:8081
```

The host port is bound to localhost and is not exposed directly to other network devices.

---

## Running the Published Docker Image

To test the published image independently:

Pull the image:

```bash
docker pull mahmoudelelfat/jenkins-python-cicd:latest
```

Start a temporary application container:

```bash
docker run -d \
  --name flask-app-demo \
  -p 127.0.0.1:8083:8080 \
  mahmoudelelfat/jenkins-python-cicd:latest
```

Test the application:

```bash
curl http://localhost:8083/
curl http://localhost:8083/build-info
curl http://localhost:8083/probe/ready
curl http://localhost:8083/probe/live
```

Remove the test container:

```bash
docker rm -f flask-app-demo
```

---

## Jenkins Configuration

The Jenkins job uses:

- Pipeline script from SCM.
- GitHub repository as the source.
- `main` as the target branch.
- `Jenkinsfile` as the pipeline script path.
- GitHub credentials for repository access.
- Docker Hub credentials stored in Jenkins.

The Docker Hub credential ID used by the pipeline is:

```text
dockerhub-credentials
```

Configure the required credentials in Jenkins before running the pipeline.

---

## Repository

**GitHub Repository:**

[jenkins-python-cicd](https://github.com/mahmoudmoustafa-coder/jenkins-python-cicd)

**Docker Hub Repository:**

[jenkins-python-cicd](https://hub.docker.com/r/mahmoudelelfat/jenkins-python-cicd)

---

## What I Learned

Through this project, I gained practical experience with:

- Building CI/CD pipelines using Jenkins.
- Integrating Jenkins with GitHub.
- Writing and maintaining Jenkinsfiles.
- Automating application testing.
- Publishing JUnit test reports.
- Building and managing Docker images.
- Working with Docker Hub.
- Managing CI/CD credentials.
- Running smoke tests and candidate tests.
- Automating application deployment on Ubuntu.
- Implementing deployment rollback protection.
- Managing Docker image lifecycle and cleanup.
- Troubleshooting real CI/CD pipeline failures.

---

**Project Focus:** DevOps | CI/CD | Jenkins | Docker | Linux | Automation