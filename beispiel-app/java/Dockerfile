# Runtime-Image: das JAR wird vorher von der Pipeline gebaut (Artefakt aus dem build-Job)
FROM eclipse-temurin:21-jre-alpine

RUN addgroup -S app && adduser -S app -G app
WORKDIR /app
COPY target/app.jar ./app.jar
USER app

EXPOSE 8080
CMD ["java", "-jar", "app.jar"]
