#!/usr/bin/env bash
set -euo pipefail

# ================= CONFIGURAÇÕES =================
KEY_PATH="${HOME}/.ssh/colab_ollama"
OLLAMA_PORT="11434"
# Interface e sub-rede privada (ajuste conforme sua VCN/VPN)
NET_IFACE="${1:-ens3}"
PRIVATE_CIDR="${2:-10.0.0.0/16}"
# =================================================

echo ">>> [1/5] Gerando chave SSH dedicada para o Colab..."
mkdir -p "${HOME}/.ssh"
chmod 700 "${HOME}/.ssh"

if [ ! -f "${KEY_PATH}" ]; then
    ssh-keygen -t ed25519 -f "${KEY_PATH}" -N "" -C "colab-ollama-tunnel"
else
    echo "Chave já existe em ${KEY_PATH}, mantendo a atual."
fi

echo ">>> [2/5] Autorizando chave com restrição (sem acesso a shell)..."
PUB_KEY="$(cat "${KEY_PATH}.pub")"
AUTH_LINE="no-pty,no-X11-forwarding,no-agent-forwarding,command=\"/bin/false\" ${PUB_KEY}"
touch "${HOME}/.ssh/authorized_keys"
chmod 600 "${HOME}/.ssh/authorized_keys"

if ! grep -Fq "${PUB_KEY}" "${HOME}/.ssh/authorized_keys"; then
    echo "${AUTH_LINE}" >> "${HOME}/.ssh/authorized_keys"
    echo "Chave adicionada ao authorized_keys."
else
    echo "Chave já presente no authorized_keys."
fi

echo ">>> [3/5] Configurando GatewayPorts no OpenSSH..."
if [ -d /etc/ssh/sshd_config.d ]; then
    echo "GatewayPorts clientspecified" | sudo tee /etc/ssh/sshd_config.d/99-colab-tunnel.conf > /dev/null
else
    if ! sudo grep -Eq "^GatewayPorts\s+clientspecified" /etc/ssh/sshd_config; then
        echo "GatewayPorts clientspecified" | sudo tee -a /etc/ssh/sshd_config > /dev/null
    fi
fi

# Valida a sintaxe antes de reiniciar para evitar perda de acesso SSH
sudo sshd -t
sudo systemctl restart ssh

echo ">>> [4/5] Liberando porta ${OLLAMA_PORT} apenas para ${PRIVATE_CIDR} na interface ${NET_IFACE}..."
if command -v ufw >/dev/null 2>&1 && sudo ufw status | grep -q "Status: active"; then
    sudo ufw allow in on "${NET_IFACE}" from "${PRIVATE_CIDR}" to any port "${OLLAMA_PORT}" proto tcp
else
    if ! sudo iptables -C INPUT -i "${NET_IFACE}" -s "${PRIVATE_CIDR}" -p tcp --dport "${OLLAMA_PORT}" -j ACCEPT 2>/dev/null; then
        sudo iptables -I INPUT -i "${NET_IFACE}" -s "${PRIVATE_CIDR}" -p tcp --dport "${OLLAMA_PORT}" -j ACCEPT
    fi
fi

echo ">>> [5/5] Concluído!"
echo ""
echo "=================================================================="
echo "COPIE O BASE64 ABAIXO E SALVE NO GOOGLE COLAB COMO: VPS_SSH_KEY"
echo "=================================================================="
base64 -w 0 "${KEY_PATH}"
echo ""
echo "=================================================================="
echo "Lembre-se de liberar TCP ${OLLAMA_PORT} para ${PRIVATE_CIDR} na Security List da nuvem."