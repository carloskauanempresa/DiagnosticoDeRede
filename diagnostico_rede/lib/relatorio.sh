status_para_texto() {
  if (($1 == 0)); then
    echo "OK"
  else
    echo "PROBLEMA"
  fi
}

escrever_conteudo_relatorio() {
  local destino="$1"
  local dominio="$2"
  local st_interfaces st_ip st_rotas st_dns st_conect

  echo "RELATÓRIO DE DIAGNÓSTICO DE REDE"
  echo "Data/hora da execução: $(date '+%d/%m/%Y %H:%M:%S')"
  echo "Computador: $(uname -n)"
  echo "Sistema:    $(uname -sr)"
  echo

  obter_info_interfaces
  st_interfaces=$?
  echo
  obter_enderecos_ip
  st_ip=$?
  echo
  gerar_diagnostico_rotas
  st_rotas=$?
  echo
  gerar_diagnostico_dns "${dominio}"
  st_dns=$?
  echo
  gerar_diagnostico_conectividade "${destino}"
  st_conect=$?
  echo

  imprimir_secao "RESUMO"
  printf '%-10s %s\n' "STATUS" "ITEM"
  printf '%-10s %s\n' "$(status_para_texto "${st_interfaces}")" "Interfaces de rede"
  printf '%-10s %s\n' "$(status_para_texto "${st_ip}")" "Endereçamento IP"
  printf '%-10s %s\n' "$(status_para_texto "${st_rotas}")" "Roteamento/rota padrão"
  printf '%-10s %s\n' "$(status_para_texto "${st_dns}")" "DNS"
  printf '%-10s %s\n' "$(status_para_texto "${st_conect}")" "Conectividade"
}

gerar_relatorio() {
  local destino="$1"
  local dominio="$2"
  local arquivo

  if ! mkdir -p "${DIR_RELATORIOS}" 2>/dev/null || [[ ! -w "${DIR_RELATORIOS}" ]]; then
    err "Sem permissão para gravar em ${DIR_RELATORIOS}."
    return 1
  fi

  arquivo="${DIR_RELATORIOS}/relatorio_rede_$(date '+%Y-%m-%d_%H-%M-%S').txt"

  if ! : >"${arquivo}" 2>/dev/null; then
    err "Não foi possível criar o arquivo ${arquivo}."
    return 1
  fi

  escrever_conteudo_relatorio "${destino}" "${dominio}" >>"${arquivo}" 2>&1

  if [[ ! -s "${arquivo}" ]]; then
    err "O relatório ${arquivo} ficou vazio (falha na gravação)."
    return 1
  fi
  echo "${arquivo}"
}
