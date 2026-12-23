# Serves the web build and co-op rooms from one small container.
#   ./build.sh && docker build -t pawa . && docker run -p 8090:8090 pawa
FROM node:22-alpine
WORKDIR /app
COPY server/server.js server/
COPY build/web build/web
USER node
ENV PORT=8090
EXPOSE 8090
HEALTHCHECK CMD wget -qO- http://localhost:8090/health || exit 1
CMD ["node", "server/server.js"]
