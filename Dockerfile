FROM ghcr.io/openchamber/openchamber:latest

# Alles sauber als root in globale Systempfade (/usr/local/bin) installieren
USER root

# 1. chmod-Patch für Synology anwenden
RUN for DIR in /root/.bun/install/global /usr/local/lib /home/openchamber/.bun/install/global /home/openchamber/.npm-global/lib; do \
        FILE="$DIR/node_modules/@openchamber/web/server/lib/opencode/settings-runtime.js"; \
        if [ -f "$FILE" ]; then \
            sed -i -E "s/if \([^)]*process\.platform !== 'win32'\) await fsPromises\.chmod/if (false) await fsPromises\.chmod/g" "$FILE" && \
            echo "chmod-Patch angewendet auf $FILE"; \
        fi; \
    done

# 2. OpenCode CLI auf die neueste Version bringen + Symlink für openchamber setzen
RUN bun add -g --trust opencode-ai@latest \
    && mkdir -p /home/openchamber/.opencode/bin \
    && ln -sf "$(which opencode)" /home/openchamber/.opencode/bin/opencode \
    && chown -R openchamber:openchamber /home/openchamber/.opencode

# 3. GitHub CLI – aktuelles Release direkt nach /usr/local/bin installieren
RUN bun -e "const r=await fetch('https://github.com'+'/cli/cli/releases/latest');const v=r.url.split('/tag/v').pop();const t=await fetch('https://github.com'+'/cli/cli/releases/download/v'+v+'/gh_'+v+'_linux_amd64.tar.gz');if(!t.ok)throw new Error('HTTP '+t.status);await Bun.write('/tmp/gh.tgz',t);" \
    && tar -xzf /tmp/gh.tgz -C /tmp \
    && install -m 0755 /tmp/gh_*_linux_amd64/bin/gh /usr/local/bin/gh \
    && rm -rf /tmp/gh.tgz /tmp/gh_*_linux_amd64

# Zurück zum unprivilegierten Benutzer für den sicheren Betrieb
USER openchamber
