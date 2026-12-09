FROM ghcr.io/openchamber/openchamber:latest

USER openchamber

# 1. OpenChamber Web auf die allerneueste Version bringen (via Bun)
RUN bun add -g @openchamber/web@latest

# 2. chmod-Patch für Synology auf den richtigen Bun-Pfad anwenden
RUN SETTINGS_RUNTIME="/home/openchamber/.bun/install/global/node_modules/@openchamber/web/server/lib/opencode/settings-runtime.js"; \
    if [ -f "$SETTINGS_RUNTIME" ]; then \
        sed -i -E "s/if \([^)]*process\.platform !== 'win32'\) await fsPromises\.chmod/if (false) await fsPromises\.chmod/g" "$SETTINGS_RUNTIME" && \
        echo "chmod-Patch: $(grep -c 'if (false) await fsPromises\.chmod' "$SETTINGS_RUNTIME") Stellen"; \
    else \
        echo "WARNUNG: settings-runtime.js nicht gefunden, Patch uebersprungen"; \
    fi

# 3. OpenCode CLI aktualisieren + Symlink setzen
RUN bun remove -g opencode-ai || true \
    && bun add -g @opencode/cli@latest \
    && mkdir -p /home/openchamber/.opencode/bin \
    && ln -sf /home/openchamber/.bun/bin/opencode /home/openchamber/.opencode/bin/opencode

# 4. GitHub CLI – aktuelles Release über Bun herunterladen
RUN mkdir -p /home/openchamber/.local/bin \
    && bun -e "const r=await fetch('https://github.com'+'/cli/cli/releases/latest');const v=r.url.split('/tag/v').pop();const t=await fetch('https://github.com'+'/cli/cli/releases/download/v'+v+'/gh_'+v+'_linux_amd64.tar.gz');if(!t.ok)throw new Error('HTTP '+t.status);await Bun.write('/tmp/gh.tgz',t);" \
    && tar -xzf /tmp/gh.tgz -C /tmp \
    && install -m 0755 /tmp/gh_*_linux_amd64/bin/gh /home/openchamber/.local/bin/gh \
    && rm -rf /tmp/gh.tgz /tmp/gh_*_linux_amd64

ENV PATH=/home/openchamber/.local/bin:$PATH
