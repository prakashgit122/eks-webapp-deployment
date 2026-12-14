# jenkins-docker-k8s-deployment: Deploy a Java Web Application on AWS EKS Using Jenkins

## Project Overview

In this project, we deploy a Java web application on Amazon EKS using Jenkins CI/CD.

We use two EC2 instances:

- **EKS Management Host** – creates and manages the EKS cluster.
- **Jenkins Server** – automates the application build, Docker image creation, Docker Hub push, and Kubernetes deployment.

The complete application delivery process is automated using Jenkins.

## Project Architecture

```text
Developer
    |
    v
GitHub
    |
    v
Jenkins
    |
    v
Maven Build
    |
    v
Docker Image Build
    |
    v
Docker Hub Push
    |
    v
Kubernetes Deploy
    |
    v
AWS EKS
    |
    +--------------+
    |              |
  Pod 1          Pod 2
    |              |
    +--------------+
    |
    v
Kubernetes Service
    |
    v
AWS LoadBalancer
    |
    v
Web Application
```

## Technologies Used

| Technology | Purpose                                |
|------------|----------------------------------------|
| AWS EC2    | EKS Management Host and Jenkins Server |
| AWS EKS    | Managed Kubernetes cluster             |
| Jenkins    | CI/CD automation                       |
| GitHub     | Source code management                 |
| Maven      | Application build                      |
| Java 21    | Java runtime and build environment     |
| Docker     | Application containerization           |
| Docker Hub | Docker image registry                  |
| Kubernetes | Container orchestration                |
| eksctl     | EKS cluster creation                   |
| kubectl    | Kubernetes management                  |
| AWS CLI    | AWS resource management                |
| Ubuntu     | Server operating system                |

---

## Step 1 – Create the EKS Management Host in AWS

First, we create an Ubuntu EC2 instance that will be used to create and manage our EKS cluster.

### 1. Launch EC2 Instance

Open **AWS Console → EC2 → Launch Instance** and use the following configuration:

| Configuration | Value               |
|---------------|---------------------|
| Name          | EKS Management Host |
| AMI           | Ubuntu              |
| Instance Type | t2.medium           |
| Region        | ap-south-1 (Mumbai) |

Connect to the instance using SSH.

### 2. Install kubectl

Execute the following commands on the EKS Management Host.

```bash
# Download kubectl
curl -O https://s3.us-west-2.amazonaws.com/amazon-eks/1.36.2/2026-07-05/bin/linux/amd64/kubectl

# Give executable permission
chmod +x kubectl

# Move it to the system path
sudo mv kubectl /usr/local/bin/kubectl

# Verify
kubectl version --client
```

### 3. Install AWS CLI

```bash
# unzip is required first
sudo apt install unzip

# Download AWS CLI
curl "https://awscli.amazonaws.com/awscli-exe-linux-x86_64.zip" -o "awscliv2.zip"
unzip awscliv2.zip
sudo ./aws/install

# Verify
aws --version
```

### 4. Install eksctl

```bash
# Download and extract eksctl
ARCH=amd64
PLATFORM=$(uname -s)_$ARCH

curl -sLO "https://github.com/eksctl-io/eksctl/releases/latest/download/eksctl_$PLATFORM.tar.gz"

tar -xzf eksctl_$PLATFORM.tar.gz -C /tmp && rm eksctl_$PLATFORM.tar.gz

sudo install -m 0755 /tmp/eksctl /usr/local/bin/eksctl

# Verify
eksctl version
```

---

## Step 2 – Create an IAM Role and Attach It to the EKS Host and Jenkins Server

> You can create the role right after creating your instances and attach it then.

We need AWS permissions to create and manage the EKS cluster.

### 1. Create the IAM Role

Open **AWS Console → IAM → Roles → Create Role**.

1. Select **AWS Service**.
2. Select **EC2** as the use case.
3. Attach the required permissions for this lab.
4. Enter the role name: `eksrole`

### 2. Attach the IAM Role

Attach the `eksrole` IAM role to both EC2 instances:

1. EKS Management Host
2. Jenkins Server

Navigation:

**EC2 → Instances → Select Instance → Actions → Security → Modify IAM Role → Select `eksrole` and save.**

### Verify the IAM Role

Run this command on the EKS Management Host:

```bash
aws sts get-caller-identity
```

---

## Step 3 – Create the EKS Cluster Using eksctl

Execute:

```bash
eksctl create cluster --name jenkins-devops-cluster \
  --region ap-south-1 \
  --node-type t2.medium \
  --nodes 2 --nodes-min 2 --nodes-max 2 \
  --zones ap-south-1a,ap-south-1b
```

This command creates:

- The EKS cluster
- Two worker nodes
- Required networking resources
- Associated AWS infrastructure

> If you don't specify the node count, 2 nodes are created by default. Cluster creation takes some time, so wait until the process completes.

Check the cluster nodes:

```bash
kubectl get nodes
```

**Result:** both worker nodes should show status `Ready`. Our EKS cluster is now ready.

---

## Step 4 – Create the Jenkins Server in AWS

### Launch the Jenkins EC2 Instance

| Configuration | Value          |
|---------------|----------------|
| Name          | Jenkins Server |
| AMI           | Ubuntu         |
| Instance Type | t2.large       |
| Region        | ap-south-1     |

Configure the Security Group inbound rules:

| Type       | Port         |
|------------|--------------|
| SSH        | 22 (My IP)   |
| Custom TCP | 8080 (My IP) |

For security, restrict SSH and Jenkins access to trusted IP addresses where possible.

Attach the `eksrole` IAM role to this instance.

---

## Step 5 – Install Java 21 on the Jenkins Server

```bash
sudo apt update
sudo apt install fontconfig openjdk-21-jre
java -version
```

---

## Step 6 – Install Jenkins (Long Term Support Release)

```bash
sudo wget -O /etc/apt/keyrings/jenkins-keyring.asc \
  https://pkg.jenkins.io/debian-stable/jenkins.io-2026.key

echo "deb [signed-by=/etc/apt/keyrings/jenkins-keyring.asc] https://pkg.jenkins.io/debian-stable binary/" | \
  sudo tee /etc/apt/sources.list.d/jenkins.list > /dev/null

sudo apt update
sudo apt install jenkins

# Enable and start Jenkins
sudo systemctl enable jenkins
sudo systemctl start jenkins

# Check Jenkins status
sudo systemctl status jenkins
```

### Access Jenkins in the Browser

Open the following URL:

```text
http://<JENKINS-PUBLIC-IP>:8080/
```

Get the initial administrator password:

```bash
sudo cat /var/lib/jenkins/secrets/initialAdminPassword
```

Copy the password and complete the Jenkins initial setup. Install the required plugins and create the Jenkins administrator account.

---

## Step 7 – Configure Maven as a Global Tool

We configure Maven directly in Jenkins so that Jenkins can use it during the application build.

**Manage Jenkins → Tools → Maven Installations → Add Maven**

Set the Maven installation name to: `Maven`

---

## Step 8 – Install Docker on the Jenkins Server

```bash
sudo apt update
sudo apt install docker.io -y

# Add the Jenkins user to the Docker group
sudo usermod -aG docker jenkins

sudo systemctl start docker
sudo systemctl enable docker
sudo systemctl restart jenkins

# Verify
sudo docker version
```

---

## Step 9 – Install AWS CLI on the Jenkins Server

```bash
sudo apt install unzip

curl "https://awscli.amazonaws.com/awscli-exe-linux-x86_64.zip" -o "awscliv2.zip"
unzip awscliv2.zip
sudo ./aws/install

# Verify
aws --version
```

---

## Step 10 – Install kubectl on the Jenkins Server

Execute the following commands on the **Jenkins Server**.

```bash
curl -O https://s3.us-west-2.amazonaws.com/amazon-eks/1.36.2/2026-07-05/bin/linux/amd64/kubectl
chmod +x kubectl
sudo mv kubectl /usr/local/bin/kubectl

# Verify
kubectl version --client
```

---

## Step 11 – Configure the Jenkins Server to Access the EKS Cluster

1. On the **EKS Management Host**, print the kube config (it contains the cluster information) and copy it:

   ```bash
   cat ~/.kube/config
   ```

2. On the **Jenkins Server**, create the config and paste the copied data:

   ```bash
   cd /var/lib/jenkins
   sudo mkdir .kube
   sudo vim .kube/config
   ```

3. Check the EKS nodes:

   ```bash
   kubectl get nodes
   ```

---

## Step 12 – Prepare the Application Source Code

GitHub repository: <https://github.com/prakashgit122/eks-webapp-deployment.git>

Project structure:

```text
eks-webapp-deployment/
│
├── pom.xml
├── Dockerfile
├── Jenkinsfile
│
├── kubernetes/
│   ├── deployment.yml
│   └── service.yml
│
└── src/
    └── main/
        └── webapp/
            └── index.jsp
```

### 1. Configure pom.xml

| Configuration  | Value                 |
|----------------|-----------------------|
| Group ID       | com.prakash           |
| Artifact ID    | eks-webapp-deployment |
| Version        | 3.0-RELEASE           |
| Packaging      | war                   |
| Final WAR Name | maven-web-app         |

WAR plugin configuration:

```xml
<configuration>
  <failOnMissingWebXml>false</failOnMissingWebXml>
</configuration>
```

This allows the WAR package to be built without requiring a `web.xml` file.

### 2. Configure the Dockerfile

```dockerfile
# Select the Tomcat base image
FROM tomcat:latest

# Port on which the application runs inside the container
EXPOSE 8080

# Place the WAR file inside Tomcat's webapps directory
COPY target/maven-web-app.war /usr/local/tomcat/webapps/maven-web-app.war
```

Our application context path is `/maven-web-app/`.

---

## Step 13 – Configure Docker Hub Credentials

We use Docker Hub to store our application image.

Docker Hub repository: `dockerp11/eks-webapp:latest`

### Generate a Docker Hub Access Token

1. Log in to Docker Hub.
2. Open **Account Settings → Personal Access Tokens**.
3. Generate a new access token.
4. Copy and securely save the token.

### Add Credentials in Jenkins

**Manage Jenkins → Credentials → System → Global credentials → Add Credentials**

| Field    | Value                                        |
|----------|----------------------------------------------|
| Kind     | Username with password                       |
| Username | dockerp11                                    |
| Password | Docker Hub PAT (the token copied from Docker Hub) |
| ID       | dockerhub-credentials                        |

---

## Step 14 – Configure Kubernetes Manifests

Create `deployment.yml` and `service.yml` in the `kubernetes/` folder.

| Component               | Port |
|-------------------------|------|
| Browser to LoadBalancer | 80   |
| Kubernetes Service      | 80   |
| Application container   | 8080 |
| Tomcat                  | 8080 |

---

## Step 15 – Create the Jenkins CI/CD Pipeline

Job name: `webapp-ci-cd`

Configure the GitHub repository: <https://github.com/prakashgit122/eks-webapp-deployment.git>

Select **Pipeline script from SCM**, or configure the job to use the Jenkinsfile from the repository.

### 15.1 Jenkinsfile

```groovy
pipeline {
    agent any

    tools {
        maven 'Maven'
    }

    stages {
        stage('Build') {
            steps {
                echo "Building the application"
                sh 'mvn clean package'
            }
        }

        stage('Docker Build') {
            steps {
                sh 'docker build -t dockerp11/eks-webapp:latest .'
            }
        }

        stage('Docker Push') {
            steps {
                withCredentials([usernamePassword(
                    credentialsId: 'dockerhub-credentials',
                    usernameVariable: 'DOCKER_USER',
                    passwordVariable: 'DOCKER_PASS'
                )]) {
                    sh 'echo "$DOCKER_PASS" | docker login -u "$DOCKER_USER" --password-stdin'
                    sh 'docker push dockerp11/eks-webapp:latest'
                }
            }
        }

        stage('kubernetes deploy') {
            steps {
                sh 'kubectl apply -f kubernetes/deployment.yml'
                sh 'kubectl apply -f kubernetes/service.yml'
            }
        }
    }
}
```

### 15.2 Pipeline Stages

**Stage 1 – Build**

```bash
mvn clean package
```

Maven builds the Java application and generates the WAR file.

**Stage 2 – Docker Build**

```bash
docker build -t dockerp11/eks-webapp:latest .
```

Docker creates the application image.

**Stage 3 – Docker Push**

```bash
docker push dockerp11/eks-webapp:latest
```

Jenkins pushes the image to Docker Hub using the stored credentials.

**Stage 4 – Kubernetes Deploy**

```bash
kubectl apply -f kubernetes/deployment.yml
kubectl apply -f kubernetes/service.yml
```

Jenkins deploys the application to our EKS cluster.

---

## Step 16 – Execute the Jenkins Pipeline

1. Open the Jenkins dashboard.
2. Select `webapp-ci-cd` → click **Build Now**.
3. Open the build number → select **Console Output**.
4. Verify that all stages are successful.

Final result: `Finished: SUCCESS`

Our CI/CD pipeline is now complete.

---

## Step 17 – Verify the Application Deployment

After successful pipeline execution, we verified the application from the EKS Management Host.

### 17.1 Check Worker Nodes

```bash
kubectl get nodes
```

Both worker nodes should show `Ready`.

### 17.2 Check Application Pods

```bash
kubectl get pods
```

Our application had two running pods:

```text
eks-webapp-deployment-6598949f58-vbldn   1/1   Running   0
eks-webapp-deployment-6598949f58-zf499   1/1   Running   0
```

### 17.3 Check the Kubernetes Service

```bash
kubectl get svc
```

```text
eks-webapp-service   LoadBalancer   10.100.122.97   <LOADBALANCER-DNS>
```

The external DNS name is generated by AWS.

### 17.4 Check Service Endpoints

```bash
kubectl get endpoints eks-webapp-service
```

Our endpoints were:

```text
192.168.26.19:8080
192.168.62.91:8080
```

This confirmed that the Service was connected to both application pods.

### 17.5 Access the Application in the Browser

Get the LoadBalancer DNS:

```bash
kubectl get svc eks-webapp-service
```

URL format:

```text
http://<LOADBALANCER-DNS>/maven-web-app/
```

The `/maven-web-app/` path comes from the WAR filename configured in our Dockerfile.

### 17.6 Verify the Application Using curl

```bash
curl -I http://<LOADBALANCER-DNS>/maven-web-app/
```

---

## Step 18 – Troubleshooting During the Project

### Issue 1 – Maven POM Parsing Error

**Cause:** Invalid extra text or characters were present after the closing `</project>` tag.

**Resolution:** Corrected the POM XML structure and removed the extra text.

### Issue 2 – Maven WAR Build Error

**Cause:** The WAR build failed because of the missing `web.xml` configuration.

**Resolution:** Added the following configuration to the Maven WAR plugin:

```xml
<failOnMissingWebXml>false</failOnMissingWebXml>
```

### Issue 3 – Application Not Opening in Browser

**Cause:** The application URL needed the Tomcat context path.

**Resolution:** Used the correct URL:

```text
http://<LOADBALANCER-DNS>/maven-web-app/
```

We also used HTTP instead of HTTPS because HTTPS had not been configured.

Verify the application response:

```bash
curl -I http://<LOADBALANCER-DNS>/maven-web-app/
```

Expected response:

```text
HTTP/1.1 200
```

---

## Step 19 – AWS Resource Cleanup and Deletion

After verifying that the application was running successfully, we deleted the AWS infrastructure to avoid unnecessary charges.

All project resources were created in `ap-south-1`.

### 1. Delete the Application LoadBalancer

**AWS Console → EC2 → Load Balancers**

1. Find the LoadBalancer associated with our application Service.
2. Select the LoadBalancer.
3. Choose **Actions → Delete load balancer** and confirm deletion.

### 2. Delete the EKS Node Group

**AWS Console → EKS → Clusters → jenkins-devops-cluster → Compute**

Select the node group `ng-ba3808e1`, choose **Delete**, and wait until the node group deletion completes.

### 3. Delete the EKS Cluster

After the node group is deleted:

**AWS Console → EKS → Clusters → jenkins-devops-cluster → Delete**

### 4. Terminate the Jenkins EC2 Server

**AWS Console → EC2 → Instances**

Select the Jenkins Server → **Instance state → Terminate instance** and confirm termination.

### 5. Terminate the EKS Management Host

Select the EKS Management Host → **Instance state → Terminate instance** and confirm termination.

### 6. Delete the NAT Gateway

**AWS Console → VPC → NAT Gateways**

Select the NAT Gateway created for the project and choose **Delete NAT Gateway**. Wait until the status shows `Deleted`.

### 7. Check EBS Volumes

Confirm that no leftover EBS volumes remain.

### 8. Check CloudFormation Stacks

**AWS Console → CloudFormation → Stacks**

If a stack shows `DELETE_FAILED`, inspect the failure reason and remaining resources before taking further action.

CloudFormation itself does not charge for retaining a stack, but resources managed by the stack may still incur charges.

> **Note:** Deleting resources does not remove charges that have already been incurred.

---

## Final Project Result

**Successfully completed and application verified.**
