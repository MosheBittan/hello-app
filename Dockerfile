FROM ghcr.io/nginx/nginx-unprivileged:1.31.10-alpine3.24-slim
COPY index.html /usr/share/nginx/html/
