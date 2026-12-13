# uses Tomcat as the application server.
FROM tomcat:latest
# It tells Docker, our application uses port 8080.
EXPOSE 8080
# copies our Maven-generated WAR into Tomcat.
COPY target/maven-web-app.war /usr/local/tomcat/webapps/maven-web-app.war

# Why don't we need more commands?
Tomcat's official image already provides several things,
 so we don't need to write(CMD,RUN..).  
- Java runtime.
- Tomcat server.
- Tomcat startup configuration.
- Default application directory.
- Startup command.