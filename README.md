# WinSupport-Tool

Ferramenta CLI (Command Line Interface) desenvolvida em PowerShell para automação de rotinas de suporte técnico, diagnóstico e manutenção de estações de trabalho Windows.

Desenvolvido para Analistas de Suporte, SysAdmins e Profissionais de TI que necessitam de agilidade no atendimento N1 e N2.

## Funcionalidades

A ferramenta centraliza mais de 20 comandos dispersos do Windows em um dashboard unificado:

### Rede e Conectividade
* **Diagnóstico de IP:** Visualização rápida de configurações de rede.
* **Teste de Latência:** Ping automatizado para Gateway e DNS externos.
* **Reset de Pilha TCP/IP:** Solução "um clique" para problemas de navegação (Flush DNS, Reset Winsock).
* **Reinício Seguro de Adaptador:** Função com trava de segurança para evitar desconexão em acessos remotos.

### Sistema e Manutenção
* **Limpeza Profunda:** Remoção de temporários do Usuário e do Sistema.
* **Spooler Fix:** Reinício rápido do serviço de impressão travado.
* **Health Check:** Monitoramento de serviços críticos (Windows Update, Defender, etc).

### Performance e Otimização
* **Tuning de Energia:** Ativação forçada do plano de Alto Desempenho.
* **Otimização de Storage:** Execução de TRIM (SSD) ou Desfragmentação (HDD).
* **Windows Update Fix:** Limpeza de cache de atualizações corrompidas (`SoftwareDistribution`).

### Backup e Segurança
* **Backup Versionado:** Backup da Área de Trabalho com timestamp (evita sobrescrita).
* **Diagnóstico de Hardware:** Leitura de status S.M.A.R.T. de discos e saúde de bateria.
* **Logs de Auditoria:** Todas as ações são registradas em `C:\WinSupport_Tool\Logs`.

## Pré-requisitos

* **Sistema Operacional:** Windows 10 ou Windows 11.
* **Permissões:** Acesso de Administrador (o script solicita elevação automaticamente).
* **PowerShell:** Versão 5.1 ou superior.

## Como Utilizar

1. Baixe o arquivo `WinSupport-Tool.ps1`.
2. Clique com o botão direito no arquivo e selecione **"Executar com o PowerShell"**.
3. O script verificará se você tem privilégios de administrador. Caso não tenha, solicitará a elevação.

### Execução via Terminal

Caso a execução de scripts esteja bloqueada no seu ambiente, utilize o comando abaixo para executar sem alterar a política global de segurança:

```powershell

powershell -ExecutionPolicy Bypass -File .\WinSupport-Tool.ps1
