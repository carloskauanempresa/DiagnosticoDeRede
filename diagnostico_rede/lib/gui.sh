exibir_menu_principal() {
  local destino="$1"
  local dominio="$2"
  yad --list --title="${APP_TITULO}" --center --width=520 --height=430 \
    --text="<b>Selecione uma funcionalidade:</b>
Destino externo: ${destino}  |  Domínio DNS: ${dominio}" \
    --column="Nº" --column="Funcionalidade" \
    --print-column=1 --separator="" \
    --button="Sair:1" --button="Abrir:0" \
    1 "Identificação das interfaces de rede" \
    2 "Diagnóstico de endereçamento IP" \
    3 "Diagnóstico de roteamento" \
    4 "Diagnóstico de DNS" \
    5 "Teste de conectividade" \
    6 "Validar IPv4 / nome de host (regex)" \
    7 "Gerar relatório" \
    8 "Configurar destinos de teste" 2>/dev/null
}

exibir_diagnostico() {
  local titulo="$1"
  shift
  local saida
  local mensagem="Diagnóstico concluído sem problemas."

  if ! saida="$(executar_com_aguarde "Executando: ${titulo}..." "$@")"; then
    mensagem="ATENÇÃO: foram detectados problemas. Veja os detalhes abaixo."
  fi
  mostrar_texto "${titulo}" "${mensagem}" <<<"${saida}"
}

acao_interfaces() {
  exibir_diagnostico "Interfaces de rede" obter_info_interfaces
}

acao_enderecamento() {
  exibir_diagnostico "Endereçamento IP" obter_enderecos_ip
}

acao_roteamento() {
  exibir_diagnostico "Roteamento" gerar_diagnostico_rotas
}

acao_dns() {
  local dominio
  dominio="$(pedir_texto "DNS" "Domínio para testar a resolução:" "$1")" \
    || return 0
  if ! validar_hostname "${dominio}"; then
    mostrar_erro "Nome de domínio inválido: '${dominio}'."
    return 1
  fi
  exibir_diagnostico "DNS" gerar_diagnostico_dns "${dominio}"
}

acao_conectividade() {
  local destino
  destino="$(pedir_texto "Conectividade" "Destino externo (IPv4 ou host):" \
    "$1")" || return 0
  if ! validar_destino "${destino}"; then
    mostrar_erro "Destino inválido: '${destino}'. Use um IPv4 ou nome de host."
    return 1
  fi
  exibir_diagnostico "Conectividade" gerar_diagnostico_conectividade \
    "${destino}"
}

acao_validar_entrada() {
  local valor
  valor="$(pedir_texto "Validação" "Digite um IPv4 ou nome de host:" "")" \
    || return 0
  if validar_ipv4 "${valor}"; then
    mostrar_info "'${valor}' é um endereço IPv4 válido \
($(classificar_ipv4 "${valor}"))."
  elif validar_hostname "${valor}"; then
    mostrar_info "'${valor}' é um nome de host/domínio válido."
  else
    mostrar_erro "'${valor}' não é um IPv4 nem um nome de host válido."
  fi
}

acao_relatorio() {
  local arquivo
  if ! arquivo="$(executar_com_aguarde "Gerando relatório, aguarde..." \
    gerar_relatorio "$1" "$2")"; then
    mostrar_erro "Falha ao gravar o relatório. Verifique as permissões."
    return 1
  fi
  if [[ ! -r "${arquivo}" ]]; then
    mostrar_erro "Não foi possível ler o relatório gerado: ${arquivo}"
    return 1
  fi
  mostrar_texto "Relatório" "Relatório salvo em: ${arquivo}" <"${arquivo}"
}

acao_configurar_destinos() {
  local valores
  local destino
  local dominio

  valores="$(yad --form --title="${APP_TITULO} - Configuração" --center \
    --width=450 --field="Destino externo (IPv4 ou host)" \
    --field="Domínio para teste de DNS" "$1" "$2" \
    --button="Cancelar:1" --button="Salvar:0" 2>/dev/null)" || return 1

  IFS='|' read -r destino dominio _ <<<"${valores}"
  if ! validar_destino "${destino}"; then
    mostrar_erro "Destino externo inválido: '${destino}'."
    return 1
  fi
  if ! validar_hostname "${dominio}"; then
    mostrar_erro "Domínio inválido: '${dominio}'."
    return 1
  fi
  echo "${destino}|${dominio}"
}
