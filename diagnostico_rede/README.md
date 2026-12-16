# Ferramenta de Diagnóstico de Rede (Bash + YAD)

Projeto da disciplina **Programação de Scripts** – IFPB / CSTRC.

Ferramenta gráfica para Linux que coleta, valida e apresenta informações de
configuração e conectividade de rede: interfaces, endereçamento IP,
roteamento, DNS, testes de ping e geração de relatório.

## 1. Como executar

```bash
# Dependências (Debian/Ubuntu)
sudo apt install yad iproute2 iputils-ping coreutils gawk

chmod +x diagnostico_rede.sh
./diagnostico_rede.sh
```

Os relatórios são salvos na pasta `relatorios/`, ao lado do script, com nome
no formato `relatorio_rede_AAAA-MM-DD_HH-MM-SS.txt`.

## 2. Estrutura do projeto

```
diagnostico_rede/
├── diagnostico_rede.sh   # Script principal: constantes, carga dos módulos e main
├── lib/
│   ├── utils.sh          # Erros, janelas YAD genéricas, dependências
│   ├── validacao.sh      # Expressões regulares (IPv4 e nomes de host)
│   ├── interfaces.sh     # Identificação das interfaces de rede
│   ├── enderecamento.sh  # Diagnóstico de endereçamento IP
│   ├── roteamento.sh     # Tabela de rotas, rota padrão e gateway
│   ├── dns.sh            # Servidores DNS e teste de resolução
│   ├── conectividade.sh  # Testes de ping (gateway e destino externo)
│   ├── relatorio.sh      # Geração do relatório em arquivo
│   └── gui.sh            # Menu principal e ações da interface gráfica
├── .shellcheckrc         # Configuração do ShellCheck
└── .editorconfig         # Configuração do shfmt
```

### Ideia central da arquitetura

O projeto separa **coleta/diagnóstico** de **apresentação**:

- Os módulos de diagnóstico (`interfaces`, `enderecamento`, `roteamento`,
  `dns`, `conectividade`) **só escrevem texto em STDOUT** e retornam um
  **código de saída** (0 = OK, diferente de 0 = problema).
- O módulo `gui.sh` chama essas funções e mostra o texto em janelas YAD.
- O módulo `relatorio.sh` chama **as mesmas funções** e grava o texto em arquivo.

Assim, nenhuma lógica de rede é duplicada: a janela e o relatório mostram
exatamente o mesmo diagnóstico. Se alguém perguntar "por que as funções não
abrem janelas diretamente?", a resposta é: para poderem ser reutilizadas no
relatório.

## 3. Explicação de cada arquivo e função

### 3.1 `diagnostico_rede.sh` (principal)

- **`set -o nounset`**: o script para se usar uma variável não definida
  (evita erros silenciosos por erro de digitação).
- **`set -o pipefail`**: um pipeline retorna erro se *qualquer* comando dele
  falhar, não só o último.
- **`SCRIPT_DIR`**: descobre a pasta do script, para encontrar `lib/` e
  `relatorios/` mesmo executando de outro diretório.
- **Constantes `readonly`** (MAIÚSCULAS, como manda o Google Style Guide):
  título, pastas, destino externo padrão (`8.8.8.8`), domínio padrão
  (`www.google.com`), parâmetros do ping e do DNS, lista de dependências e
  de módulos.

| Função | O que faz |
|---|---|
| `verificar_modulos` | Confere se cada arquivo de `lib/` existe e pode ser lido antes do `source`. Trata o erro de **leitura de arquivo**. |
| `main` | Verifica ambiente gráfico e dependências; depois fica em laço exibindo o menu e chamando a ação escolhida com `case`. Guarda o destino externo e o domínio atuais em variáveis `local`, que são passadas como argumento às ações. |

No final, o script carrega os módulos com `source` e chama `main "$@"`.

### 3.2 `lib/utils.sh` (utilitários)

| Função | O que faz |
|---|---|
| `err` | Escreve mensagem de erro com data/hora em **STDERR** (recomendação do Google Style Guide). |
| `escapar_markup` | Troca `&`, `<` e `>` por entidades, pois o YAD interpreta texto como marcação Pango. |
| `mostrar_erro` | Janela YAD de erro + registro em STDERR via `err`. |
| `mostrar_info` | Janela YAD de informação. |
| `mostrar_texto` | Janela `yad --text-info` que exibe o texto recebido em STDIN, com fonte monoespaçada (para as tabelas ficarem alinhadas). |
| `pedir_texto` | Caixa `yad --entry` para o usuário digitar um valor; retorna diferente de 0 se cancelar. |
| `executar_com_aguarde` | Abre uma janela "aguarde" em segundo plano (`&`), executa o comando, depois fecha a janela com `kill` e devolve o código de saída do comando. Usado em ping e DNS, que demoram. |
| `imprimir_secao` | Imprime um cabeçalho padronizado de seção. |
| `indentar` | Adiciona recuo em cada linha lida da entrada padrão. |
| `verificar_ambiente_grafico` | Confere se `DISPLAY` ou `WAYLAND_DISPLAY` existe; sem isso o YAD não abre. |
| `verificar_dependencias` | Usa `command -v` para cada ferramenta em `DEPENDENCIAS`. Trata o erro de **ferramenta ausente**. |

### 3.3 `lib/validacao.sh` (regex)

**IPv4** – cada octeto aceita só valores de 0 a 255, sem zero à esquerda:

```
(25[0-5]|2[0-4][0-9]|1[0-9]{2}|[1-9]?[0-9])
  250-255   200-249    100-199    0-99
```

A regex completa é `^OCTETO(\.OCTETO){3}$`: um octeto e mais três precedidos
de ponto. `^` e `$` obrigam o texto inteiro a casar (sem lixo antes/depois).

**Nome de host** – cada rótulo (parte entre pontos) segue a RFC 1123:

```
[A-Za-z0-9]([A-Za-z0-9-]{0,61}[A-Za-z0-9])?
```

Começa e termina com letra ou número, pode ter hífen no meio e tem no máximo
63 caracteres (1 + 61 + 1). O nome completo é
`^(ROTULO\.)*ROTULO$`, com no máximo 253 caracteres.

| Função | O que faz |
|---|---|
| `validar_ipv4` | Retorna 0 se o texto casa com `REGEX_IPV4`. |
| `validar_hostname` | Confere tamanho (≤ 253), rejeita textos só com números e pontos (ex.: `999.1.1.1` é IP inválido, não nome) e aplica `REGEX_HOSTNAME`. |
| `validar_destino` | Aceita IPv4 **ou** nome de host. |
| `classificar_ipv4` | Diz se o IP é loopback (127.x), link-local (169.254.x), privado (10.x, 172.16–31.x, 192.168.x) ou público. |

Resultados testados:

| Entrada | Resultado |
|---|---|
| `192.168.0.1`, `255.255.255.255`, `0.0.0.0` | IPv4 válido |
| `256.1.1.1`, `192.168.01.1`, `1.2.3`, `a.b.c.d` | IPv4 inválido |
| `www.google.com`, `localhost`, `ifpb.edu.br` | host válido |
| `-abc.com`, `abc-.com`, `999.1.1.1`, `a b.com`, `sub_dom.com` | host inválido |

Detalhe técnico: a regex fica em variável e é usada **sem aspas** em
`[[ "${ip}" =~ ${REGEX_IPV4} ]]`. Se tivesse aspas, o Bash trataria o padrão
como texto literal e não como regex.

### 3.4 `lib/interfaces.sh`

| Função | O que faz |
|---|---|
| `listar_interfaces` | `ip -o link show` gera uma linha por interface; o `awk` extrai o nome e remove sufixos como `@if5` de interfaces virtuais. |
| `ler_atributo_interface` | Lê um arquivo de `/sys/class/net/<iface>/` (estado, MAC, MTU); devolve `?` se não puder ler. |
| `obter_info_interfaces` | Monta a tabela (interface, estado, MAC, MTU), conta interfaces além da loopback e quantas estão `up`. Retorna 1 se não há interfaces (ou só a `lo`) – erro **ausência de interfaces**. Avisa se nenhuma está ativa. |

### 3.5 `lib/enderecamento.sh`

| Função | O que faz |
|---|---|
| `obter_enderecos_ip` | Lê `ip -o addr show` (uma linha por endereço). Para cada IPv4, remove o prefixo (`${endereco%/*}`), **valida com regex** e classifica a faixa. Retorna 1 se nenhuma interface, fora a loopback, tem IPv4. |

### 3.6 `lib/roteamento.sh`

| Função | O que faz |
|---|---|
| `obter_gateway_padrao` | Em `ip route show default` (ex.: `default via 192.168.0.1 dev eth0`), pega o 3º campo e valida como IPv4. Retorna 1 se não há rota padrão. |
| `obter_interface_padrao` | Procura a palavra `dev` na rota padrão e devolve o campo seguinte. |
| `gerar_diagnostico_rotas` | Mostra a tabela de rotas completa e destaca gateway e interface da rota padrão. Erro **inexistência de rota padrão**. |

### 3.7 `lib/dns.sh`

| Função | O que faz |
|---|---|
| `obter_servidores_dns` | Usa `resolvectl dns` (systemd-resolved) se existir; senão lê as linhas `nameserver` de `/etc/resolv.conf`. Retorna 1 se não há servidores e 2 se o arquivo não pôde ser lido. |
| `resolver_nome` | Valida o nome com regex e resolve com `getent ahosts` (mesmo mecanismo dos programas do sistema), protegido por `timeout` para não travar. Retorna 1 se a resolução falhar. |
| `gerar_diagnostico_dns` | Lista os servidores (indicando IPv4/IPv6) e mostra o teste de resolução. Explica o `127.0.0.53` (resolvedor local do systemd). Erro **falha na resolução DNS**. |

### 3.8 `lib/conectividade.sh`

| Função | O que faz |
|---|---|
| `testar_ping` | Executa `ping -c 3 -W 2`. Usa `LC_ALL=C` para a saída sair em inglês e poder extrair a perda de pacotes (`grep`) e a latência média (5º campo da linha `rtt`, separando por `/`). |
| `testar_gateway` | Obtém o gateway; se não existir, informa "não realizado" (retorno 2); senão faz o ping. |
| `testar_destino_externo` | Valida o destino (IPv4 ou host) e faz o ping. |
| `gerar_diagnostico_conectividade` | Executa os dois testes e retorna 0 só se ambos passarem. Erro **falha de conectividade**. |

### 3.9 `lib/relatorio.sh`

| Função | O que faz |
|---|---|
| `status_para_texto` | Converte código de saída em `OK` ou `PROBLEMA`. |
| `escrever_conteudo_relatorio` | Escreve cabeçalho (data/hora, nome do computador, sistema), executa todos os diagnósticos, guarda o código de cada um e imprime um **resumo**. |
| `gerar_relatorio` | Cria a pasta `relatorios/`, confere permissão de escrita, cria o arquivo com data/hora no nome, grava o conteúdo e confere se o arquivo não ficou vazio. Erro de **gravação de arquivo**. |

Por que o arquivo é criado vazio primeiro (`: > arquivo`)? Para separar dois
tipos de falha: "não consegui gravar o arquivo" e "algum teste de rede
falhou". Uma falha de rede não deve ser confundida com erro de gravação.

### 3.10 `lib/gui.sh`

| Função | O que faz |
|---|---|
| `exibir_menu_principal` | `yad --list` com as 8 opções; `--print-column=1` devolve só o número escolhido. Mostra no topo o destino e o domínio configurados. |
| `exibir_diagnostico` | Função genérica: executa um diagnóstico com janela de espera e exibe o resultado, com aviso se houve problema. |
| `acao_interfaces`, `acao_enderecamento`, `acao_roteamento` | Opções 1–3: chamam `exibir_diagnostico` com a função correspondente. |
| `acao_dns` | Opção 4: pede o domínio, valida e executa o diagnóstico DNS. |
| `acao_conectividade` | Opção 5: pede o destino, valida e executa os testes de ping. |
| `acao_validar_entrada` | Opção 6: o usuário digita um valor e vê se é IPv4 válido, host válido ou inválido (útil para demonstrar a regex). |
| `acao_relatorio` | Opção 7: gera o relatório e mostra o conteúdo e o caminho do arquivo. |
| `acao_configurar_destinos` | Opção 8: formulário `yad --form` para trocar destino externo e domínio de teste; valida ambos antes de aceitar. |

## 4. Mapa do tratamento de erros

| Situação exigida | Onde é tratada |
|---|---|
| a) Ausência de interfaces | `obter_info_interfaces` (retorna 1) |
| b) Inexistência de rota padrão | `obter_gateway_padrao`, `gerar_diagnostico_rotas`, `testar_gateway` |
| c) Falha na resolução DNS | `resolver_nome`, `gerar_diagnostico_dns` |
| d) Falha de conectividade | `testar_ping`, `gerar_diagnostico_conectividade` |
| e) Ferramentas ausentes | `verificar_dependencias`, `verificar_ambiente_grafico` |
| f) Leitura/gravação de arquivos | `verificar_modulos`, `obter_servidores_dns` (resolv.conf), `gerar_relatorio`, `acao_relatorio` |

Além disso, entradas inválidas do usuário (IP/host mal formados) são
rejeitadas com regex antes de qualquer teste.

## 5. Boas práticas (Google Shell Style Guide)

- Cabeçalho de arquivo descrevendo o conteúdo.
- Comentário em toda função com `Globals`, `Arguments`, `Outputs` e `Returns`.
- Indentação de 2 espaços, linhas curtas, `then`/`do` na mesma linha.
- Funções e variáveis em `minusculas_com_underline`; constantes em
  `MAIUSCULAS` e `readonly`.
- Variáveis de função declaradas com `local`.
- Declaração e atribuição com `$(...)` separadas quando o código de saída
  importa (ex.: `local saida` e depois `saida="$(...)"`), pois
  `local x="$(cmd)"` esconde o erro de `cmd`.
- Sempre `"${variavel}"` com aspas e chaves; `$(...)` em vez de crases;
  `[[ ... ]]` em vez de `[ ... ]`; `(( ... ))` para aritmética.
- Mensagens de erro em STDERR; função `main` no fim, chamada com `main "$@"`.
- Bibliotecas com extensão `.sh` e sem permissão de execução; só o script
  principal é executável.

## 6. ShellCheck e shfmt

```bash
shfmt -d .                                # sem diferenças = já formatado
shellcheck -x diagnostico_rede.sh lib/*.sh   # 0 avisos
```

- **shfmt** lê o `.editorconfig`: 2 espaços (`indent_size`), `case`
  indentado (`switch_case_indent`) e operadores `|`/`&&` no início da linha
  seguinte (`binary_next_line`).
- **ShellCheck** lê o `.shellcheckrc`: `source-path=SCRIPTDIR` e
  `external-sources=true` permitem que ele siga os `source` dos módulos.

### Avisos corrigidos durante o desenvolvimento

- **SC2181** (testar `$?` indiretamente) em `exibir_diagnostico`: trocado por
  `if ! saida="$(...)"; then`.
- **SC2001** (usar `sed` para algo simples): trocado pela função `indentar`.

### Aviso mantido com justificativa

- **SC2154** ("variável referenciada mas não atribuída"), desativado no topo
  de `utils.sh`, `dns.sh`, `conectividade.sh`, `relatorio.sh` e `gui.sh`.
  **Justificativa:** quando o ShellCheck analisa um módulo isoladamente, ele
  não sabe que as constantes (`APP_TITULO`, `PING_TIMEOUT` etc.) são
  definidas com `readonly` no script principal, que carrega o módulo com
  `source`. As variáveis existem em tempo de execução; definir as constantes
  em um só lugar evita duplicação e inconsistência. O comentário acima de
  cada diretiva explica isso no próprio código.
