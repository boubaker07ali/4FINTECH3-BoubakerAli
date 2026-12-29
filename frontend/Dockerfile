# Etape 1 : dependances npm
FROM node:22-alpine AS deps
WORKDIR /app
COPY package.json package-lock.json ./
RUN npm ci --no-audit --no-fund

# Etape 2 : tests unitaires (Jenkins construit cette etape seule avec --target test)
FROM deps AS test
COPY . .
RUN npx ng test --watch=false

# Etape 3 : compilation Angular pour la production
FROM deps AS build
COPY . .
RUN npm run build

# Etape 4 : image finale, nginx sert les fichiers statiques. Node n'est plus dedans.
FROM nginx:alpine
RUN apk upgrade --no-cache
COPY nginx.conf /etc/nginx/conf.d/default.conf
COPY --from=build /app/dist/frontend/browser /usr/share/nginx/html
EXPOSE 80
