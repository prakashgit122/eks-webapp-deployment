# uses Tomcat as the application server.
FROM tomcat:latest
# It tells Docker, our application uses port 8080.
EXPOSE 8080
# copies our Maven-generated WAR into Tomcat.
COPY target/maven-web-app.war /usr/local/tomcat/webapps/maven-web-app.war
