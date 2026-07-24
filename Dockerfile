# ---------- Dependencies Stage ----------
FROM node:20-alpine AS deps

WORKDIR /app

COPY package*.json ./

# Install all dependencies
RUN npm ci

# ---------- Runtime Stage ----------
FROM node:20-alpine

WORKDIR /app

ENV NODE_ENV=production

# Copy application source
COPY . .

# Copy installed dependencies
COPY --from=deps /app/node_modules ./node_modules

# Create .env from example if one isn't mounted
RUN cp .env.example .env

EXPOSE 3000

CMD ["npm", "start"]
