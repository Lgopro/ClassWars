# Class Wars online server. Build from the project root:
#   docker build -t classwars-server .   (Railway and Render find this Dockerfile automatically)
#   docker run -p 8080:8080 classwars-server
FROM debian:bookworm-slim
RUN apt-get update && apt-get install -y --no-install-recommends ca-certificates curl unzip libfontconfig1 \
    && rm -rf /var/lib/apt/lists/*
ARG GODOT_VERSION=4.3-stable
RUN curl -fsSL -o /tmp/godot.zip https://github.com/godotengine/godot/releases/download/${GODOT_VERSION}/Godot_v${GODOT_VERSION}_linux.x86_64.zip \
    && unzip /tmp/godot.zip -d /opt && mv /opt/Godot_v${GODOT_VERSION}_linux.x86_64 /usr/local/bin/godot && rm /tmp/godot.zip
WORKDIR /app
COPY . /app
# Import resources once at build time (the server only needs scripts and card data).
RUN godot --headless --path /app --import || true
ENV PORT=8080
EXPOSE 8080
CMD ["godot", "--headless", "--path", "/app", "res://server/server_main.tscn"]
