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