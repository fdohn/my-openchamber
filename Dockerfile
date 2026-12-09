FROM ghcr.io/openchamber/openchamber:latest

# 1. Als root nur den chmod-Patch und die GitHub CLI installieren
USER root

RUN for DIR in /root/.bun/install/global /usr/local/lib /home/openchamber/.bun/install/global /home/openchamber/.npm-global/lib; do \
        FILE="$DIR/node_modules/@openchamber/web/server/lib/opencode/settings-runtime.js"; \
        if [ -f "$FILE" ]; then \
            sed -i -E "s/if \([^)]*process\.platform !== 'win32'\) await fsPromises\.chmod/if (false) await fsPromises\.chmod/g" "$FILE" && \
            echo "chmod-Patch angewendet auf $FILE"; \
        fi; \
    done

RUN mkdir -p /home/openchamber/.local/bin \
    && bun -e "const r=await fetch('https://github.com'+'/cli/cli/releases/latest');const v=r.url.split('/tag/v').pop();const t=await fetch('https://github.com'+'/cli/cli/releases/download/v'+v+'/gh_'+v+'_linux_amd64.tar.gz');if(!t.ok)throw new Error('HTTP '+t.status);await Bun.write('/tmp/gh.tgz',t);" \
    && tar -xzf /tmp/gh.tgz -C /tmp \
    && install -m 0755 /tmp/gh_*_linux_amd64/bin/gh /home/openchamber/.local/bin/gh \
    && rm -rf /tmp/gh.tgz /tmp/gh_*_linux_amd64 \
    && chown -R openchamber:openchamber /home/openchamber/.local

# 2. Zurück zu openchamber-User wechseln, BEVOR OpenCode installiert wird!
USER openchamber

# 3. OpenCode CLI direkt im Home-Verzeichnis von openchamber installieren (mit --trust für das Binary)
RUN bun remove -g opencode-ai || true \
    && bun add -g --trust @opencode/cli@latest \
    && mkdir -p /home/openchamber/.opencode/bin \
    && ln -sf /home/openchamber/.bun/bin/opencode /home/openchamber/.opencode/bin/opencode

ENV PATH=/home/openchamber/.bun/bin:/home/openchamber/.local/bin:$PATH
