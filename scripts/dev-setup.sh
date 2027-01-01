#!/usr/bin/env bash
# One-time development environment setup for Minnow (macOS).
# - ensures Go is on PATH (~/tools/go)
# - installs mkcert (via go install) and trusts its local CA (sudo)
# - generates the lab TLS certificates
# - adds the *.test host entries to /etc/hosts (sudo)
set -euo pipefail
cd "$(dirname "$0")/.."

export PATH="$HOME/tools/go/bin:$HOME/go/bin:$PATH"

echo "==> go"
go version

if ! command -v mkcert >/dev/null; then
	echo "==> installing mkcert"
	go install filippo.io/mkcert@latest
fi
MKCERT="$(command -v mkcert)"

echo "==> trusting the local CA (sudo)"
"$MKCERT" -install

echo "==> generating lab certificates (lab/cert.pem, lab/key.pem)"
mkdir -p lab
"$MKCERT" -cert-file lab/cert.pem -key-file lab/key.pem \
	login.test cdn.test lure.test captcha.test

echo "==> /etc/hosts entries (sudo)"
if ! grep -q 'lure.test' /etc/hosts; then
	echo '127.0.0.1 login.test cdn.test lure.test captcha.test' | sudo tee -a /etc/hosts
fi

cat <<'EOF'

Setup complete. Next:

  # terminal 1 — the target lab (primary :8080, cdn :8081, captcha :8082, solver :8083)
  go run ./lab

  # terminal 2 — minnow in front of it (note: -domain includes the listener
  # port, so rewritten URLs point back at :8443)
  go run ./cmd/minnow serve -config phishlets/lab-login.yaml -domain lure.test:8443 \
      -tls-cert lab/cert.pem -tls-key lab/key.pem

  # pre-flight audit (from a third terminal, anytime)
  go run ./cmd/minnow test -phishlet phishlets/lab-login.yaml \
      -url http://login.test:8080/captcha-login

Then browse https://lure.test:8443/signin — lab password:
  correct horse battery staple
EOF
