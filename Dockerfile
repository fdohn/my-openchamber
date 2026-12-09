FROM ghcr.io/openchamber/openchamber:latest

# Kurz zu root wechseln, um globale Pakete & Patches schreiben zu dürfen
USER root

# 1. OpenChamber Web auf die allerneueste Version bringen (via Bun)
RUN bun add -g @openchamber/web@latest

# 2. chmod-Patch für Synology anwenden (sucht automatisch alle globalen Pfade ab)
RUN for DIR in /root/.bun/install/global /usr/local/lib /home/openchamber/.bun/install/global /home/openchamber/.npm-global/lib; do \
        FILE="$DIR/node_modules/@openchamber/web/server/lib/opencode/settings-runtime.js"; \
        if [ -f "$FILE" ]; then \
            sed -i -E "s/if \([^)]*process\.platform !== 'win32'\) await fsPromises\.chmod/if (false) await fsPromises\.chmod/g" "$FILE" && \
            echo "chmod-Patch angewendet auf $FILE: $(grep -c 'if (false) await fsPromises\.chmod' "$FILE") Stellen"; \
        fi; \
    done

# 3. OpenCode CLI aktualisieren + Symlink für openchamber-User setzen
RUN bun remove -g opencode-ai || true \
    && bun add -g @opencode/cli@latest \
    && mkdir -p /home/openchamber/.opencode/bin \
    && ln -sf $(which opencode) /home/openchamber/.opencode/bin/opencode \
    && chown -R openchamber:openchamber /home/openchamber/.opencode

# 4. GitHub CLI – aktuelles Release über Bun herunterladen
RUN mkdir -p /home/openchamber/.local/bin \
    && bun -e "const r=await fetch('https://github.com'+'/cli/cli/releases/latest');const v=r.url.split('/tag/v').pop();const t=await fetch('https://github.com'+'/cli/cli/releases/download/v'+v+'/gh_'+v+'_linux_amd64.tar.gz');if(!t.ok)throw new Error('HTTP '+t.status);await Bun.write('/tmp/gh.tgz',t);" \
    && tar -xzf /tmp/gh.tgz -C /tmp \
    && install -m 0755 /tmp/gh_*_linux_amd64/bin/gh /home/openchamber/.local/bin/gh \
    && rm -rf /tmp/gh.tgz /tmp/gh_*_linux_amd64 \
    && chown -R openchamber:openchamber /home/openchamber/.local

# Zurück zum unprivilegierten Benutzer für den sicheren Betrieb
USER openchamber

ENV PATH=/home/openchamber/.local/bin:$PATH
