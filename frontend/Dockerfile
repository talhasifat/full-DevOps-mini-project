# syntax=docker/dockerfile:1

ARG NODE_VERSION=24-alpine
ARG APP_VERSION=1.0.0

FROM node:${NODE_VERSION} AS build
ARG APP_VERSION
WORKDIR /app

# Install dependencies and build the static frontend assets.
COPY package.json ./
RUN npm install --no-audit --no-fund

COPY . .
ENV APP_VERSION=${APP_VERSION}
RUN npm run build

FROM node:${NODE_VERSION} AS runtime
ARG APP_VERSION
WORKDIR /app

ENV NODE_ENV=development \
    PORT=8080 \
    APP_VERSION=${APP_VERSION}

LABEL org.opencontainers.image.title="opsflow-rigel-frontend" \
      org.opencontainers.image.version="${APP_VERSION}" \
      org.opencontainers.image.description="OpsFlow Rigel frontend static build"

# Create a non-root runtime user with a fixed UID (>1024 app port).
RUN addgroup -g 1001 -S appgroup \
    && adduser -u 1001 -S appuser -G appgroup

# Remove global npm/npx/corepack from runtime image (only node is needed at runtime).
RUN rm -rf /usr/local/lib/node_modules/npm \
           /usr/local/lib/node_modules/corepack \
           /usr/local/bin/npm \
           /usr/local/bin/npx \
           /usr/local/bin/corepack

# Copy only built assets and a minimal static server (no nginx).
COPY --from=build --chown=1001:1001 /app/dist ./dist
COPY --chown=1001:1001 docker-server.mjs ./docker-server.mjs

USER 1001:1001

EXPOSE 8080

CMD ["node", "docker-server.mjs"]
