# Pré-requisitos
## Conta no Google Colab com acesso a GPU (ex: L4 24 GB).

VPS Linux acessível via SSH com roteamento privado/VPN (WireGuard) até sua estação de trabalho.

Regra de entrada (Ingress) na nuvem permitindo TCP 11434 apenas para a sub-rede privada (nunca 0.0.0.0/0).

1. Preparar a VPS Ponte (1x apenas)
Clone o repositório na VPS ponte e execute o script passando a interface de rede e a faixa privada da VCN/VPN:

```Bash
chmod +x scripts/setup-vps-tunnel.sh
./scripts/setup-vps-tunnel.sh ens3 10.0.0.0/16
```
Copie o bloco Base64 exibido ao final do script.

2. Configurar o Google Colab
Crie um notebook no Colab com ambiente Python 3 + GPU L4.

No menu lateral esquerdo (Secrets / Chave), cadastre e ative o acesso ao notebook para:

VPS_USER: usuário SSH da VPS ponte (ex: ubuntu)

VPS_PUBLIC_IP: IP público da VPS ponte

VPS_PRIVATE_IP: IP privado da VPS ponte alcançável pela VPN

VPS_SSH_KEY: chave privada em Base64 gerada na etapa anterior

Copie as 4 células de colab/ollama_colab_tunnel.py e execute em ordem.

Valide no PC (com VPN ativa):

```Bash
curl http://<VPS_PRIVATE_IP>:11434
```
### Retorno esperado: Ollama is running

3. Conectar no VS Code
Continue
Copie vscode/config.example.yaml para ~/.continue/config.yaml e substitua <VPS_PRIVATE_IP> pelo IP privado da VPS ponte.

Cline / Roo Code
API Provider: Ollama

Base URL: http://<VPS_PRIVATE_IP>:11434

Model ID: qwen2.5-coder:14b

Context Window: 16384

4. Subir Interface Web (Open WebUI via Docker)
Na VPS com Docker (acessível apenas via VPN):

Bash
cd open-webui
cp .env.example .env
nano .env  # Defina OLLAMA_BASE_URL com o IP privado real
docker compose up -d
Acesse http://<IP_PRIVADO_VPS_DOCKER>:3000 pelo navegador com a VPN ativa.

# Boas práticas
Economia de créditos: Ao terminar, desconecte o Colab em Ambiente de execução > Desconectar e excluir ambiente de execução.

Segurança: Nunca faça commit do arquivo .env, de chaves SSH ou do config.yaml com IPs reais.