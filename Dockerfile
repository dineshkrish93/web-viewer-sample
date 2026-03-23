# Stage 1: Build
FROM node:18-alpine AS builder

WORKDIR /app

# Copy package files
COPY package.json .npmrc ./

# Install dependencies
RUN npm install

# Copy source
COPY index.html tsconfig.json tsconfig.node.json vite.config.ts stream.config.json ./
COPY src/ ./src/

# Build
RUN npm run build

# Stage 2: Serve
FROM nginx:alpine

# Copy built assets
COPY --from=builder /app/dist /usr/share/nginx/html

# Copy entrypoint that injects SIGNALING_PORT at runtime
COPY entrypoint.sh /entrypoint.sh
RUN chmod +x /entrypoint.sh

EXPOSE 80

ENTRYPOINT ["/entrypoint.sh"]
