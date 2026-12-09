FROM ghcr.io/coyotle/openchamber:latest

USER openchamber

# App-Version unabhängig vom Image-Builder aus npm ziehen
RUN npm install -g --force @openchamber/web@latest

# chmod-Patch erneut anwenden (npm install überschreibt die gepatchte Datei)
RUN SETTINGS_RUNTIME="$(npm root -g)/@openchamber/web/server/lib/opencode/settings-runtime.js"; \
    if [ -f "$SETTINGS_RUNTIME" ]; then \
        sed -i -E "s/if \([^)]*process\.platform !== 'win32'\) await fsPromises\.chmod/if (false) await fsPromises\.chmod/g" "$SETTINGS_RUNTIME" && \
        echo "chmod-Patch: $(grep -c 'if (false) await fsPromises\.chmod' "$SETTINGS_RUNTIME") Stellen"; \
    else \
        echo "WARNUNG: settings-runtime.js nicht gefunden, Patch uebersprungen"; \
    fi

# OpenCode v2 + Symlink auf den erwarteten Pfad
RUN npm uninstall -g opencode-ai || true \
    && npm install -g --allow-scripts=@opencode/cli @opencode/cli@latest \
    && mkdir -p /home/openchamber/.opencode/bin \
    && ln -sf /home/openchamber/.npm-global/bin/opencode /home/openchamber/.opencode/bin/opencode

# GitHub CLI – Download über Node, kein curl, kein root
RUN mkdir -p /home/openchamber/.local/bin \
    && node -e "fetch('https://github.com'+'/cli/cli/releases/latest').then(r=>{const v=r.url.split('/tag/v').pop();return fetch('https://github.com'+'/cli/cli/releases/download/v'+v+'/gh_'+v+'_linux_amd64.tar.gz')}).then(r=>r.ok?r.arrayBuffer():Promise.reject(new Error('HTTP '+r.status))).then(b=>require('fs').writeFileSync('/tmp/gh.tgz',Buffer.from(b)))" \
    && tar -xzf /tmp/gh.tgz -C /tmp \
    && install -m 0755 /tmp/gh_*_linux_amd64/bin/gh /home/openchamber/.local/bin/gh \
    && rm -rf /tmp/gh.tgz /tmp/gh_*_linux_amd64

ENV PATH=/home/openchamber/.local/bin:$PATH
