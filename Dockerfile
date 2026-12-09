FROM ghcr.io/openchamber/openchamber:latest

# 1. Als root den chmod-Patch auf den echten Pfad im Image anwenden & GitHub CLI installieren
USER root

RUN find /home/openchamber -name "settings-runtime.js" -exec sed -i -E "s/if \([^)]*process\.platform !== 'win32'\) await fsPromises\.chmod/if (false) await fsPromises\.chmod/g" {} +

RUN bun -e "const r=await fetch('https://github.com'+'/cli/cli/releases/latest');const v=r.url.split('/tag/v').pop();const t=await fetch('https://github.com'+'/cli/cli/releases/download/v'+v+'/gh_'+v+'_linux_amd64.tar.gz');if(!t.ok)throw new Error('HTTP '+t.status);await Bun.write('/tmp/gh.tgz',t);" \
    && tar -xzf /tmp/gh.tgz -C /tmp \
    && install -m 0755 /tmp/gh_*_linux_amd64/bin/gh /usr/local/bin/gh \
    && rm -rf /tmp/gh.tgz /tmp/gh_*_linux_amd64

# 2. Als openchamber-User die offizielle OpenCode Standalone-Binary direkt nach ~/.opencode/bin/opencode installieren
USER openchamber

RUN curl -fsSL https://opencode.ai | bash

ENV PATH=/home/openchamber/.opencode/bin:$PATH
