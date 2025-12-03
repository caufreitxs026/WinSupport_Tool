<#
    .SYNOPSIS
    WinSupport-Tool - Ferramenta de Automacao para Suporte TI e SysAdmin
    
    .DESCRIPTION
    Script modular para diagnostico, reparo, otimizacao e manutencao de estacoes de trabalho Windows.
    Desenvolvido para agilizar rotinas de Helpdesk N1/N2.

    .NOTES
    Requer privilegios de Administrador.
    Versao: 2.0.0 Stable
#>

# ==============================================================================
# 1. AUTO-ELEVACAO DE PRIVILEGIOS
# ==============================================================================
$identity = [Security.Principal.WindowsIdentity]::GetCurrent()
$principal = [Security.Principal.WindowsPrincipal]$identity

if (-not $principal.IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)) {
    Write-Host "[!] Solicitando permissoes de Administrador..." -ForegroundColor Yellow
    $process = Start-Process -FilePath "powershell.exe" -ArgumentList "-ExecutionPolicy Bypass -File `"$PSCommandPath`"" -Verb RunAs -PassThru
    exit
}

# ==============================================================================
# 2. CONFIGURACAO DE AMBIENTE (CAMINHOS DINAMICOS)
# ==============================================================================
# Cria pasta de trabalho na raiz do sistema (Ex: C:\WinSupport_Tool)
$workDir = "$env:SystemDrive\WinSupport_Tool"
$logsDir = "$workDir\Logs"
$backupDir = "$workDir\Backups"

# Garante a existencia das pastas
if (-not (Test-Path $logsDir)) { New-Item -Path $logsDir -ItemType Directory -Force | Out-Null }
if (-not (Test-Path $backupDir)) { New-Item -Path $backupDir -ItemType Directory -Force | Out-Null }

$logFile = "$logsDir\audit_log.txt"

function Escrever-Log {
    param([string]$mensagem)
    $timestamp = Get-Date -Format "yyyy-MM-dd HH:mm:ss"
    $logEntry = "[$timestamp] [USER:$env:USERNAME] $mensagem"
    Add-Content -Path $logFile -Value $logEntry
}

function Pause {
    Write-Host "`nPressione qualquer tecla para voltar ao menu..." -ForegroundColor DarkGray
    $null = $Host.UI.RawUI.ReadKey("NoEcho,IncludeKeyDown")
}

function Limpar-Tela { Clear-Host }

# ==============================================================================
# 3. MENU DASHBOARD
# ==============================================================================
function Mostrar-Menu {
    Limpar-Tela
    
    # Coleta de dados (WMI/CIM)
    $osInfo = Get-CimInstance Win32_OperatingSystem
    $biosInfo = Get-CimInstance Win32_Bios
    $diskInfo = Get-Volume -DriveLetter $env:SystemDrive.Substring(0,1)
    
    # Uptime
    $uptimeSpan = (Get-Date) - $osInfo.LastBootUpTime
    $uptimeStr = "{0}d {1}h {2}m" -f $uptimeSpan.Days, $uptimeSpan.Hours, $uptimeSpan.Minutes

    Write-Host "================================================================" -ForegroundColor Cyan
    Write-Host " WinSupport-Tool v2.0 | FERRAMENTA DE DIAGNOSTICO TI" -ForegroundColor White
    Write-Host "================================================================" -ForegroundColor Cyan
    Write-Host " HOSTNAME : $env:COMPUTERNAME"
    Write-Host " USUARIO  : $env:USERNAME"
    Write-Host " SISTEMA  : $($osInfo.Caption) (Build $($osInfo.BuildNumber))"
    Write-Host " SERIAL   : $($biosInfo.SerialNumber)"
    Write-Host " UPTIME   : $uptimeStr"
    Write-Host " STORAGE  : $([math]::Round($diskInfo.SizeRemaining / 1GB, 2)) GB Livres de $([math]::Round($diskInfo.Size / 1GB, 2)) GB"
    Write-Host "================================================================" -ForegroundColor Cyan
    
    Write-Host " [ REDE E CONECTIVIDADE ]"
    Write-Host " 1. Ver IP e Detalhes de Rede"
    Write-Host " 2. Testar Conectividade (Ping Estendido)"
    Write-Host " 3. Reset Completo de Rede (Flush DNS/Winsock)"
    Write-Host " 4. Monitorar Conexoes (Netstat)"
    Write-Host " 5. Reiniciar Adaptador (Cuidado: Acesso Remoto)"

    Write-Host "`n [ SISTEMA E MANUTENCAO ]"
    Write-Host " 6. Limpeza de Arquivos Temporarios"
    Write-Host " 7. Reiniciar Spooler de Impressao"
    Write-Host " 8. Status de Servicos Criticos"
    Write-Host " 9. Validar Licenca do Windows"
    
    Write-Host "`n [ HARDWARE E REPARO ]"
    Write-Host " 10. Saude do Disco (S.M.A.R.T.)"
    Write-Host " 11. Relatorio de Bateria (HTML)"
    Write-Host " 12. Reparar Imagem Windows (DISM)"
    Write-Host " 13. Verificar Integridade Arquivos (SFC)"

    Write-Host "`n [ OTIMIZACAO (TUNING) ]" -ForegroundColor Green
    Write-Host " 16. Ativar Plano 'Alto Desempenho'"
    Write-Host " 17. Otimizar Storage (Trim/Defrag)"
    Write-Host " 18. Reset Cache Windows Update (Fix Updates)"
    Write-Host " 19. Desativar Hibernacao (Liberar Espaco)"
    Write-Host " 20. Gerenciar Inicializacao (Startup)"

    Write-Host "`n [ DATA & BACKUP ]"
    Write-Host " 21. Backup Full Area de Trabalho"
    Write-Host " 22. Abrir Pastas do Sistema (%Temp%, Logs)"
    
    Write-Host "`n 0. Sair"
    Write-Host "----------------------------------------------------------------"
}

# ==============================================================================
# 4. MODULO DE REDE
# ==============================================================================
function Rede-Info {
    Write-Host "`n--- DETALHES DE IP ---" -ForegroundColor Yellow
    ipconfig /all
    Pause
}

function Testar-Conexao {
    $gateway = (Get-NetRoute -DestinationPrefix "0.0.0.0/0").NextHop
    Write-Host "`n--- TESTE DE LATENCIA E PACOTES ---" -ForegroundColor Yellow
    if ($gateway) {
        Write-Host "Pingando Gateway ($gateway)..."
        Test-Connection -ComputerName $gateway -Count 2 | Select-Object Address, ResponseTime, Status
    } else {
        Write-Host "Gateway Padrao nao detectado." -ForegroundColor Red
    }
    Write-Host "`nPingando DNS Publico (8.8.8.8)..."
    Test-Connection -ComputerName 8.8.8.8 -Count 2 | Select-Object Address, ResponseTime, Status
    Pause
}

function Flush-DNS-Reset-IP {
    Write-Host "`n--- REINICIALIZACAO DE PILHA DE REDE ---" -ForegroundColor Yellow
    Write-Host "1/3 Limpando Cache DNS..."
    ipconfig /flushdns | Out-Null
    Write-Host "2/3 Resetando Catalogo Winsock..."
    netsh winsock reset | Out-Null
    Write-Host "3/3 Resetando TCP/IP Stack..."
    netsh int ip reset | Out-Null
    Write-Host "Concluido. Reinicie a estacao se o problema persistir." -ForegroundColor Green
    Escrever-Log "Executado Reset Completo de Rede"
    Pause
}

function Ver-Conexoes {
    Write-Host "`nMonitorando conexoes ativas (Top 20)..."
    netstat -ano | Select-Object -First 22
    Pause
}

function Reiniciar-Rede {
    Write-Host "`n[!] ALERTA CRITICO [!]" -ForegroundColor Red -BackgroundColor Black
    Write-Host "Esta acao desativa momentaneamente a placa de rede."
    Write-Host "Se voce esta via ACESSO REMOTO (RDP/AnyDesk), a conexao CAIRA e nao voltara."
    $confirma = Read-Host "Voce esta fisicamente no computador? (S/N)"
    
    if ($confirma -eq 'S' -or $confirma -eq 's') {
        $adap = Get-NetAdapter | Where-Object { $_.Status -eq 'Up' } | Select-Object -First 1
        if ($adap) {
            Write-Host "Reiniciando interface: $($adap.Name)..."
            Disable-NetAdapter -Name $adap.Name -Confirm:$false
            Start-Sleep -Seconds 4
            Enable-NetAdapter -Name $adap.Name -Confirm:$false
            Write-Host "Interface reiniciada com sucesso." -ForegroundColor Green
            Escrever-Log "Adaptador de rede reiniciado: $($adap.Name)"
        } else {
            Write-Host "Nenhuma interface ativa encontrada."
        }
    } else {
        Write-Host "Operacao abortada por seguranca." -ForegroundColor Yellow
    }
    Pause
}

# ==============================================================================
# 5. MODULO DE SISTEMA
# ==============================================================================
function Limpar-Temporarios {
    Write-Host "`n--- HIGIENIZACAO DE TEMPORARIOS ---" -ForegroundColor Yellow
    # Lista expansivel de pastas temporarias
    $alvos = @("$env:TEMP", "$env:LOCALAPPDATA\Temp", "$env:SystemRoot\Temp")
    
    $count = 0
    foreach ($path in $alvos) {
        if (Test-Path $path) {
            Write-Host "Limpando: $path"
            $items = Get-ChildItem -Path $path -Recurse -File -Force -ErrorAction SilentlyContinue
            foreach ($item in $items) {
                try {
                    $item | Remove-Item -Force -ErrorAction Stop
                    $count++
                } catch { }
            }
        }
    }
    Write-Host "Limpeza concluida. $count arquivos removidos." -ForegroundColor Green
    Escrever-Log "Limpeza de arquivos temporarios realizada ($count arquivos)"
    Pause
}

function Reiniciar-Spooler {
    Write-Host "Reiniciando subsistema de impressao..."
    Restart-Service -Name spooler -Force
    Write-Host "Servico Spooler esta em execucao." -ForegroundColor Green
    Escrever-Log "Spooler de impressao reiniciado"
    Pause
}

function Verificar-Servicos {
    Write-Host "`n--- MONITOR DE SERVICOS CRITICOS ---" -ForegroundColor Yellow
    $lista = "Spooler", "Dnscache", "BITS", "wuauserv", "WinDefend", "TermService"
    Get-Service -Name $lista -ErrorAction SilentlyContinue | Select-Object Name, Status, StartType | Format-Table -AutoSize
    Pause
}

function Verificar-Ativacao {
    Write-Host "`n--- STATUS DE LICENCIAMENTO ---" -ForegroundColor Yellow
    cscript //nologo "$env:SystemRoot\System32\slmgr.vbs" /xpr
    Pause
}

# ==============================================================================
# 6. MODULO DE HARDWARE
# ==============================================================================
function Saude-Disco {
    Write-Host "`n--- ANALISE S.M.A.R.T (DISCOS) ---" -ForegroundColor Yellow
    try {
        Get-PhysicalDisk | Select-Object FriendlyName, MediaType, HealthStatus, OperationalStatus, @{N="Size(GB)";E={$_.Size/1GB}} | Format-Table -AutoSize
    } catch {
        Write-Host "Nao foi possivel acessar o controlador de disco (Restricao de Driver/VM)." -ForegroundColor Red
    }
    Pause
}

function Relatorio-Bateria {
    Write-Host "`nGerando diagnostico de energia..."
    $path = "$env:USERPROFILE\Desktop\BatteryReport.html"
    powercfg /batteryreport /output $path
    if (Test-Path $path) {
        Write-Host "Relatorio salvo em: $path" -ForegroundColor Green
        Start-Process $path
    } else {
        Write-Host "Falha. Dispositivo provavelmente nao possui bateria." -ForegroundColor Red
    }
    Pause
}

function Reparar-DISM {
    Write-Host "`n--- REPARO DE IMAGEM DO SISTEMA (DISM) ---" -ForegroundColor Yellow
    Write-Host "Isso verificara a loja de componentes do Windows em busca de corrupcao."
    Write-Host "Este processo pode levar 5-15 minutos."
    DISM /Online /Cleanup-Image /RestoreHealth
    Escrever-Log "Executado DISM /RestoreHealth"
    Pause
}

function Verificar-SFC {
    Write-Host "`n--- SYSTEM FILE CHECKER (SFC) ---" -ForegroundColor Yellow
    Write-Host "Verificando integridade dos arquivos protegidos do Windows..."
    sfc /scannow
    Escrever-Log "Executado SFC /Scannow"
    Pause
}

# ==============================================================================
# 7. MODULO DE OTIMIZACAO
# ==============================================================================
function Otimizar-Energia {
    Write-Host "`n--- TUNING DE ENERGIA ---" -ForegroundColor Yellow
    Write-Host "Setando esquema para ALTO DESEMPENHO..."
    # GUID padrao Windows High Performance
    powercfg /setactive 8c5e7fda-e8bf-4a96-9a85-a6e23a8c635c
    Write-Host "Perfil de energia atualizado." -ForegroundColor Green
    Escrever-Log "Perfil de energia alterado para Alto Desempenho"
    Pause
}

function Otimizar-Disco {
    Write-Host "`n--- OTIMIZACAO DE ARMAZENAMENTO ---" -ForegroundColor Yellow
    Write-Host "Iniciando retrim (SSD) ou desfragmentacao (HDD)..."
    try {
        Optimize-Volume -DriveLetter $env:SystemDrive.Substring(0,1) -Verbose
        Write-Host "Otimizacao concluida." -ForegroundColor Green
        Escrever-Log "Otimizacao de disco executada"
    } catch {
        Write-Host "Erro na otimizacao: $($_.Exception.Message)" -ForegroundColor Red
    }
    Pause
}

function Limpar-UpdateCache {
    Write-Host "`n--- REPARO WINDOWS UPDATE ---" -ForegroundColor Yellow
    Write-Host "Parando servicos WUAUSERV e BITS..."
    Stop-Service -Name wuauserv -Force -ErrorAction SilentlyContinue
    Stop-Service -Name bits -Force -ErrorAction SilentlyContinue
    
    $path = "$env:SystemRoot\SoftwareDistribution\Download"
    if (Test-Path $path) {
        Write-Host "Purgando cache de downloads corrompidos..."
        Remove-Item "$path\*" -Recurse -Force -ErrorAction SilentlyContinue
    }
    
    Write-Host "Reiniciando servicos..."
    Start-Service -Name wuauserv
    Start-Service -Name bits
    Write-Host "Cache limpo. Tente atualizar o Windows novamente." -ForegroundColor Green
    Escrever-Log "Cache do Windows Update limpo"
    Pause
}

function Desativar-Hibernacao {
    Write-Host "`n--- GERENCIAMENTO DE HIBERNACAO ---" -ForegroundColor Yellow
    Write-Host "Desativando hiberfil.sys para recuperar espaco..."
    powercfg /h off
    Write-Host "Hibernacao desativada." -ForegroundColor Green
    Escrever-Log "Hibernacao desativada"
    Pause
}

function Gerenciar-Inicializacao {
    Write-Host "`n--- GERENCIAR INICIALIZACAO ---" -ForegroundColor Yellow
    Write-Host "Abrindo Gerenciador de Tarefas > Inicializar..."
    Start-Process taskmgr
    Pause
}

# ==============================================================================
# 8. MODULO DE ARQUIVOS
# ==============================================================================
function Backup-Desktop {
    Write-Host "`n--- BACKUP DE SEGURANCA ---" -ForegroundColor Yellow
    $origem = "$env:USERPROFILE\Desktop"
    $timestamp = Get-Date -Format "yyyy-MM-dd_HH-mm"
    # Salva na pasta criada na raiz (Ex: C:\WinSupport_Tool\Backups\Desktop_DATA)
    $destino = "$backupDir\Desktop_$timestamp"

    if (!(Test-Path $destino)) { New-Item -Path $destino -ItemType Directory -Force | Out-Null }
    
    Write-Host "Iniciando copia de: $origem"
    Write-Host "Destino: $destino"
    Write-Host "Aguarde..." -ForegroundColor Cyan
    
    Copy-Item "$origem\*" -Destination $destino -Recurse -Force -ErrorAction SilentlyContinue
    
    Write-Host "Backup finalizado com sucesso." -ForegroundColor Green
    Escrever-Log "Backup Desktop realizado para $destino"
    Pause
}

function Abrir-Pastas {
    Write-Host "`n1. %TEMP%"
    Write-Host "2. %APPDATA%"
    Write-Host "3. %PROGRAMDATA%"
    Write-Host "4. Logs do Script ($logsDir)"
    $escolha = Read-Host "Selecione"
    switch ($escolha) {
        '1' { Start-Process $env:TEMP }
        '2' { Start-Process $env:APPDATA }
        '3' { Start-Process $env:PROGRAMDATA }
        '4' { Start-Process $logsDir }
        default { Write-Host "Invalido." }
    }
}

# ==============================================================================
# 9. LOOP PRINCIPAL
# ==============================================================================
do {
    Mostrar-Menu
    $opcao = Read-Host " Digite o numero da opcao"

    switch ($opcao) {
        '1'  { Rede-Info }
        '2'  { Testar-Conexao }
        '3'  { Flush-DNS-Reset-IP }
        '4'  { Ver-Conexoes }
        '5'  { Reiniciar-Rede }
        '6'  { Limpar-Temporarios }
        '7'  { Reiniciar-Spooler }
        '8'  { Verificar-Servicos }
        '9'  { Verificar-Ativacao }
        '10' { Saude-Disco }
        '11' { Relatorio-Bateria }
        '12' { Reparar-DISM }
        '13' { Verificar-SFC }
        '16' { Otimizar-Energia }
        '17' { Otimizar-Disco }
        '18' { Limpar-UpdateCache }
        '19' { Desativar-Hibernacao }
        '20' { Gerenciar-Inicializacao }
        '21' { Backup-Desktop }
        '22' { Abrir-Pastas }
        '0'  { Write-Host "Finalizando..."; Start-Sleep -Seconds 1; break }
        default { Write-Host "Opcao invalida."; Pause }
    }

} while ($true)