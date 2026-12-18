FROM eclipse-temurin:21-jre-alpine
RUN apk upgrade --no-cache && adduser -D app
USER app
COPY target/app.jar /app.jar
EXPOSE 8080
ENTRYPOINT ["java", "-XX:MaxRAMPercentage=75", "-jar", "/app.jar"]
