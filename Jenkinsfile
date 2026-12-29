pipeline {
    agent none
    options {
        timestamps()
        disableConcurrentBuilds()
        skipDefaultCheckout(true)
        skipStagesAfterUnstable()
        buildDiscarder(
            logRotator(
                numToKeepStr: '10',
                artifactNumToKeepStr: '5'
            )
        )
    }
    parameters {
        choice(
            name: 'MAVEN_PROFILE',
            choices: ['dev', 'prod'],
            description: 'Select Maven profile'
        )
        choice(
            name: 'DEPLOY_TARGET',
            choices: ['none', 'tomcat'],
            description: 'Select deployment target'
        )
    }
    environment {
        TOMCAT_URL = 'http://127.0.0.1:8080'
    }
    stages {
        stage('Continuous Integration') {
            agent { label 'day3' }
            stages {
                stage('Checkout') {
                    steps {
                        cleanWs()
                        checkout scm
                        script { env.GIT_REV = sh(script: 'git rev-parse HEAD', returnStdout: true).trim() }
                    }
                }
                stage('Parallel checks') {
                    parallel {
                        stage('Files') { steps { sh 'test -s pom.xml && test -s scripts/deploy-tomcat.sh' } }
                        stage('Metadata') {
                            steps {
                                writeJSON file: 'config.json', json: [application: 'employee-web', profile: params.MAVEN_PROFILE]
                                script {
                                    def cfg = readJSON file: 'config.json'
                                    echo "${cfg.application} / ${cfg.profile}"
                                }
                            }
                        }
                    }
                }
                stage('Build and Test') {
                    steps {
                        sh '''
                            mvn -B clean verify -P"$MAVEN_PROFILE"
                        '''
                    }
                }
                stage('SonarQube Analysis') {
                    steps {
                        withSonarQubeEnv('SonarQube') {
                            sh '''
                                mvn -B \
                                org.sonarsource.scanner.maven:sonar-maven-plugin:sonar \
                                -Dsonar.projectKey=employee-web
                            '''
                        }
                    }
                }
                stage('Save Deployment Files') {
                    steps {
                        stash(
                            name: 'application',
                            includes: 'target/employee-web.war,scripts/**'
                        )
                    }
                }
            }
            post {
                always {
                    junit(
                        testResults: 'target/surefire-reports/*.xml',
                        allowEmptyResults: true
                    )
                    script {
                        if (fileExists('target/site/jacoco/jacoco.xml')) {
                            recordCoverage(
                                tools: [[
                                    parser: 'JACOCO',
                                    pattern: 'target/site/jacoco/jacoco.xml'
                                ]]
                            )
                        }
                    }
                }
                success {
                    archiveArtifacts(
                        artifacts: 'target/employee-web.war',
                        fingerprint: true
                    )
                }
            }
        }
        stage('Quality Gate') {
            steps {
                timeout(time: 5, unit: 'MINUTES') {
                    script {
                        def gate = waitForQualityGate()
                        if (gate.status != 'OK') { error("Gate failed: ${gate.status}") }
                    }
                }
            }
        }
        stage('Deployment Approval') {
            when {
                expression {
                    params.DEPLOY_TARGET == 'tomcat'
                }
            }
            steps {
                timeout(time: 5, unit: 'MINUTES') {
                    input message: 'Approve Tomcat deployment?'
                }
            }
        }
        stage('Deploy to Tomcat') {
            when {
                beforeAgent true
                expression {
                    params.DEPLOY_TARGET == 'tomcat'
                }
            }
            agent { label 'day3' }
            steps {
                cleanWs()
                unstash 'application'
                withCredentials([
                    usernamePassword(
                        credentialsId: 'tomcat-credentials',
                        usernameVariable: 'TOMCAT_USER',
                        passwordVariable: 'TOMCAT_PASSWORD'
                    )
                ]) {
                    sh 'bash scripts/deploy-tomcat.sh'
                }
            }
        }
    }
    post {
        success {
            echo 'CI/CD pipeline completed successfully'
        }
        failure {
            echo 'CI/CD pipeline failed'
        }
        always {
            echo "Build result: ${currentBuild.currentResult}"
        }
    }
}
