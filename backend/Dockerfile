# Etape 1 : on decoupe le jar en couches (dependances / application)
FROM eclipse-temurin:17-jre-alpine AS extract
WORKDIR /build
COPY target/backend-*.jar app.jar
RUN java -Djarmode=tools -jar app.jar extract --layers --destination out

# Etape 2 : image finale, avec seulement le JRE et l'application
FROM eclipse-temurin:17-jre-alpine
# Mise a jour des paquets de l'image de base : corrige les failles signalees par Trivy
RUN apk upgrade --no-cache
RUN adduser -D -u 10001 spring
WORKDIR /app
# Les dependances changent rarement : cette grosse couche reste en cache.
# A chaque build, seule la derniere couche (quelques Ko) est renvoyee sur Docker Hub.
COPY --from=extract /build/out/dependencies/ ./
COPY --from=extract /build/out/spring-boot-loader/ ./
COPY --from=extract /build/out/snapshot-dependencies/ ./
COPY --from=extract /build/out/application/ ./
USER 10001
EXPOSE 8080
ENTRYPOINT ["java", "-XX:MaxRAMPercentage=60", "-XX:+UseSerialGC", "-jar", "app.jar"]
