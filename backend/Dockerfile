# syntax=docker/dockerfile:1

ARG NODE_VERSION=24-alpine
ARG APP_VERSION=1.0.0

FROM node:${NODE_VERSION} AS deps
WORKDIR /app

# Install only development dependencies for a smaller runtime image.
COPY package.json ./
RUN npm install --omit=dev --no-audit --no-fund

FROM node:${NODE_VERSION} AS runtime
ARG APP_VERSION
WORKDIR /app

ENV NODE_ENV=development \
    PORT=3000 \
    APP_VERSION=${APP_VERSION}

LABEL org.opencontainers.image.title="opsflow-rigel-backend" \
      org.opencontainers.image.version="${APP_VERSION}" \
      org.opencontainers.image.description="OpsFlow Rigel backend API"

# Create a non-root runtime user with a fixed UID (>1024 app port).
RUN addgroup -g 1001 -S appgroup \
    && adduser -u 1001 -S appuser -G appgroup

# Remove global npm/npx/corepack from runtime image (only node is needed at runtime).
RUN rm -rf /usr/local/lib/node_modules/npm \
           /usr/local/lib/node_modules/corepack \
           /usr/local/bin/npm \
           /usr/local/bin/npx \
           /usr/local/bin/corepack

COPY --from=deps --chown=1001:1001 /app/node_modules ./node_modules
COPY --chown=1001:1001 package.json ./
COPY --chown=1001:1001 src ./src

USER 1001:1001

EXPOSE 3000

CMD ["node", "src/server.js"]
