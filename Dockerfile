FROM node:22.20.0-alpine3.21@sha256:f40aebdd0c1959821ab6d72daecafb2cd1d4c9a958e9952c1d71b84d4458f875 AS build

WORKDIR /app

COPY package*.json ./

RUN npm ci

COPY . .

RUN npm run build

FROM nginx:1.31.10-alpine3.24@sha256:7fc0fb4af7bf006aeb31aea88069976060f8f0a0a86b667126742cc17f4e31ae

LABEL org.opencontainers.image.source="https://github.com/StanislavHst-devops/wishlist-ui"

COPY --from=build /app/dist /usr/share/nginx/html
COPY config.js.template /opt/ui/config.js.template
COPY nginx.conf.template /opt/ui/nginx.conf.template
COPY start-ui.sh /opt/ui/start-ui.sh

EXPOSE 10000

CMD ["/bin/sh", "/opt/ui/start-ui.sh"]
