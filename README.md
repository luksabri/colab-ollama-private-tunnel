# Colab Ollama + Túnel SSH Privado (VPS/VPN) + VS Code & Open WebUI

Infraestrutura para rodar LLMs open-source com GPU (NVIDIA L4/A100) no Google Colab e consumi-los de forma privada no VS Code e no navegador (Open WebUI) sem expor a porta do Ollama para a internet pública.

## Arquitetura

```text
[Google Colab (GPU L4 + Ollama)]
        │  Túnel Reverso SSH (chave dedicada sem shell)
        ▼
[VPS Ponte (IP Privado VCN/VPN :11434)]
        │  Roteamento Privado via WireGuard
        ├──► [PC Local / VS Code (Continue ou Cline)]
        └──► [VPS Docker / Open WebUI (:3000)]