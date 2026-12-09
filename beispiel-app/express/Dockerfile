# Build Stage
FROM node:20-alpine AS builder

WORKDIR /app

# Kopiere package files und installiere Dependencies
COPY package*.json ./
RUN npm install --only=production

# Production Stage
FROM node:20-alpine

WORKDIR /app

# Erstelle non-root User
RUN addgroup -g 1001 -S nodejs && \
    adduser -S nodejs -u 1001

# Kopiere node_modules aus builder stage
COPY --from=builder --chown=nodejs:nodejs /app/node_modules ./node_modules

# Kopiere Anwendungscode
COPY --chown=nodejs:nodejs index.js ./
COPY --chown=nodejs:nodejs package.json ./

# Wechsel zu non-root User
USER nodejs

# Expose Port
EXPOSE 3000

# Health Check
HEALTHCHECK --interval=30s --timeout=3s --start-period=5s --retries=3 \
  CMD node -e "require('http').get('http://localhost:3000/health', (r) => {process.exit(r.statusCode === 200 ? 0 : 1)})"

# Start App
CMD ["node", "index.js"]
