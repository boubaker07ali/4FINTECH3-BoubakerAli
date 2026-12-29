// Pipeline CI/CD - Boubaker Ali - 4FINTECH3
// Code -> Build -> Tests -> SonarQube -> Package -> Images Docker -> Docker Hub -> Kubernetes -> Verification
pipeline {
    agent any

    environment {
        DOCKERHUB   = credentials('dockerhub')          // cree DOCKERHUB_USR et DOCKERHUB_PSW, masques dans les logs
        BACK_IMAGE  = "${DOCKERHUB_USR}/boubakerali-4fintech3-gestionprojets-backend"
        FRONT_IMAGE = "${DOCKERHUB_USR}/boubakerali-4fintech3-gestionprojets-frontend"
        TAG         = "${BUILD_NUMBER}"                 // une version d'image par build : on sait toujours ce qui tourne
        KUBECONFIG  = '/var/lib/jenkins/.kube/config'
    }

    options {
        timestamps()
        disableConcurrentBuilds()
        timeout(time: 60, unit: 'MINUTES')
        buildDiscarder(logRotator(numToKeepStr: '10'))
    }

    stages {
        stage('Git') {
            steps {
                checkout scm
                sh 'git log -1 --oneline'
            }
        }

        stage('Build Back-End') {
            steps { dir('backend') { sh 'mvn -B -ntp clean compile' } }
        }

        stage('Tests Back-End') {
            steps { dir('backend') { sh 'mvn -B -ntp test' } }
            post { always { junit 'backend/target/surefire-reports/*.xml' } }
        }

        stage('Analyse SonarQube') {
            steps {
                sh 'bash scripts/sonarqube.sh start'
                dir('backend') {
                    withSonarQubeEnv('SonarQube') {
                        sh 'mvn -B -ntp org.sonarsource.scanner.maven:sonar-maven-plugin:sonar'
                    }
                }
            }
        }

        stage('Quality Gate') {
            steps {
                // On attend la fin du calcul, puis on lit le resultat. Si le seuil n'est pas atteint, le pipeline s'arrete ici.
                withSonarQubeEnv('SonarQube') { sh 'bash scripts/sonarqube.sh attendre' }
                timeout(time: 5, unit: 'MINUTES') { waitForQualityGate abortPipeline: true }
            }
            post { always { sh 'bash scripts/sonarqube.sh stop' } }   // libere 2 Go de RAM pour la suite
        }

        stage('Package') {
            steps {
                dir('backend') { sh 'mvn -B -ntp package -DskipTests' }
                archiveArtifacts artifacts: 'backend/target/*.jar', fingerprint: true
            }
        }

        stage('Tests Front-End') {
            // Les tests tournent dans l'image Node : rien a installer sur Jenkins
            steps { sh 'docker build --target test -t frontend-test frontend' }
        }

        stage('Images Docker') {
            steps {
                sh 'docker build -t $BACK_IMAGE:$TAG -t $BACK_IMAGE:latest backend'
                sh 'docker build -t $FRONT_IMAGE:$TAG -t $FRONT_IMAGE:latest frontend'
            }
        }

        stage('Scan Trivy') {
            // Bonus : cherche les failles connues (CVE) dans les images. Rapport seulement, ne bloque pas.
            steps {
                sh 'bash scripts/trivy.sh $BACK_IMAGE:$TAG  trivy-backend.txt'
                sh 'bash scripts/trivy.sh $FRONT_IMAGE:$TAG trivy-frontend.txt'
                archiveArtifacts artifacts: 'trivy-*.txt'
            }
        }

        stage('Push Docker Hub') {
            steps {
                sh 'echo "$DOCKERHUB_PSW" | docker login -u "$DOCKERHUB_USR" --password-stdin'
                sh 'docker push -q $BACK_IMAGE:$TAG  && docker push -q $BACK_IMAGE:latest'
                sh 'docker push -q $FRONT_IMAGE:$TAG && docker push -q $FRONT_IMAGE:latest'
            }
        }

        stage('Deploiement Kubernetes') {
            steps { sh 'bash scripts/deploy.sh "$DOCKERHUB_USR" "$TAG"' }
        }

        stage('Test fonctionnel') {
            // On teste comme un utilisateur : navigateur -> Front-End -> Back-End -> MySQL
            steps { sh 'bash scripts/test-fonctionnel.sh' }
        }
    }

    post {
        always {
            sh 'bash scripts/sonarqube.sh stop'
            sh 'docker logout || true'
            sh 'docker image prune -f || true'
        }
        success {
            mail to: 'ali.boubaker@esprit.tn',
                 subject: "SUCCES - ${JOB_NAME} #${BUILD_NUMBER}",
                 body: "La version ${TAG} est deployee sur Kubernetes.\nDetails : ${BUILD_URL}"
        }
        failure {
            mail to: 'ali.boubaker@esprit.tn',
                 subject: "ECHEC - ${JOB_NAME} #${BUILD_NUMBER}",
                 body: "Le pipeline a echoue. L'ancienne version tourne toujours.\nJournal : ${BUILD_URL}console"
        }
    }
}
