# %% [Célula 1] Verificar GPU e instalar dependências + Ollama
!nvidia-smi --query-gpu=name,memory.total --format=csv,noheader
!sudo apt-get update -qq && sudo apt-get install -y -qq zstd pciutils lshw openssh-client
!curl -fsSL https://ollama.com/install.sh | sh

# %% [Célula 2] Iniciar servidor Ollama em segundo plano
import os, subprocess, time, urllib.request

os.environ["OLLAMA_HOST"] = "127.0.0.1:11434"
os.environ["OLLAMA_ORIGINS"] = "*"
os.environ["OLLAMA_FLASH_ATTENTION"] = "1"
os.environ["OLLAMA_KEEP_ALIVE"] = "30m"

ollama_proc = subprocess.Popen(
    ["ollama", "serve"],
    stdout=open("/tmp/ollama.log", "w"),
    stderr=subprocess.STDOUT,
)

for _ in range(20):
    try:
        with urllib.request.urlopen("http://127.0.0.1:11434") as resp:
            if resp.status == 200:
                print("✅ Ollama rodando na porta 11434!")
                break
    except Exception:
        time.sleep(1)

# %% [Célula 3] Baixar modelo de código (ajuste conforme VRAM)
MODELO = "qwen2.5-coder:14b"
!ollama pull {MODELO}
!ollama list

# %% [Célula 4] Abrir túnel reverso SSH usando Colab Secrets
import os, base64, subprocess
from google.colab import userdata

# Cadastre estes 4 segredos no menu lateral (chave) do Google Colab:
# VPS_USER, VPS_PUBLIC_IP, VPS_PRIVATE_IP, VPS_SSH_KEY (em Base64)
VPS_USER = userdata.get("VPS_USER").strip()
VPS_PUBLIC_IP = userdata.get("VPS_PUBLIC_IP").strip()
VPS_PRIVATE_IP = userdata.get("VPS_PRIVATE_IP").strip()
ssh_key_bytes = base64.b64decode(userdata.get("VPS_SSH_KEY").strip())

os.makedirs("/root/.ssh", exist_ok=True)
with open("/root/.ssh/colab_key", "wb") as f:
    f.write(ssh_key_bytes)
os.chmod("/root/.ssh/colab_key", 0o600)

check = subprocess.run(
    ["ssh-keygen", "-y", "-f", "/root/.ssh/colab_key"],
    capture_output=True, text=True
)

if check.returncode != 0:
    print("❌ Erro ao validar a chave SSH:", check.stderr)
else:
    print(f"🔒 Túnel ativo em http://{VPS_PRIVATE_IP}:11434 (mantenha esta célula rodando)")
    proc = subprocess.run([
        "ssh", "-i", "/root/.ssh/colab_key",
        "-o", "StrictHostKeyChecking=no",
        "-o", "ServerAliveInterval=30",
        "-o", "ServerAliveCountMax=3",
        "-o", "ExitOnForwardFailure=yes",
        "-N",
        "-R", f"{VPS_PRIVATE_IP}:11434:127.0.0.1:11434",
        f"{VPS_USER}@{VPS_PUBLIC_IP}"
    ], capture_output=True, text=True)
    print("Túnel encerrado:", proc.stderr)