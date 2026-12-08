# Godot, its web export templates and its web editor, for the game and editor targets, the models' rollouts and the judges, who may run the game headless.
FROM ubuntu:24.04
ARG GODOT_VERSION=4.7.2
# xvfb, xauth and Mesa give the judges a virtual display with software OpenGL, so they can render the game and keep screenshots as evidence.
RUN apt-get update && apt-get install -y --no-install-recommends ca-certificates curl unzip git git-lfs python3 python3-pil libfontconfig1 libgl1 libxi6 libxrandr2 libxinerama1 libxcursor1 xvfb xauth libgl1-mesa-dri \
 && rm -rf /var/lib/apt/lists/*
RUN arch=$(dpkg --print-architecture | sed 's/amd64/x86_64/; s/arm64/arm64/') \
 && curl -fsSL -o /tmp/godot.zip "https://github.com/godotengine/godot/releases/download/${GODOT_VERSION}-stable/Godot_v${GODOT_VERSION}-stable_linux.${arch}.zip" \
 && unzip -q /tmp/godot.zip -d /tmp && mv /tmp/Godot_v${GODOT_VERSION}-stable_linux.${arch} /usr/local/bin/godot && rm /tmp/godot.zip
RUN curl -fsSL -o /tmp/t.tpz "https://github.com/godotengine/godot/releases/download/${GODOT_VERSION}-stable/Godot_v${GODOT_VERSION}-stable_export_templates.tpz" \
 && mkdir -p /root/.local/share/godot/export_templates/${GODOT_VERSION}.stable \
 && unzip -q /tmp/t.tpz -d /tmp/t && mv /tmp/t/templates/web_* /root/.local/share/godot/export_templates/${GODOT_VERSION}.stable/ \
 && rm -rf /tmp/t /tmp/t.tpz
# The same release's web editor, for the editor target (.gamerl/editor.sh).
RUN curl -fsSL -o /tmp/e.zip "https://github.com/godotengine/godot/releases/download/${GODOT_VERSION}-stable/Godot_v${GODOT_VERSION}-stable_web_editor.zip" \
 && mkdir -p /opt/godot-web-editor && unzip -q /tmp/e.zip -d /opt/godot-web-editor && rm /tmp/e.zip
