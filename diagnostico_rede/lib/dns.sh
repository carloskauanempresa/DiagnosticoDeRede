obter_servidores_dns() {
  local -a servidores=()

  if command -v resolvectl >/dev/null 2>&1; then
    mapfile -t servidores < <(resolvectl dns 2>/dev/null \
      | awk -F': ' 'NF > 1 { n = split($2, s, " ");
        for (i = 1; i <= n; i++) print s[i] }' | sort -u)
  fi

  if ((${#servidores[@]} == 0)); then
    if [[ ! -r "${ARQUIVO_RESOLV}" ]]; then
      err "Não foi possível ler ${ARQUIVO_RESOLV}."
      return 2
    fi
    mapfile -t servidores < <(awk '$1 == "nameserver" { print $2 }' \
      "${ARQUIVO_RESOLV}")
  fi

  ((${#servidores[@]} > 0)) || return 1
  printf '%s\n' "${servidores[@]}"
}

resolver_nome() {
  local nome="$1"
  local enderecos

  validar_hostname "${nome}" || return 2

  enderecos="$(timeout "${DNS_TIMEOUT}" getent ahosts "${nome}" 2>/dev/null \
    | awk '{ print $1 }' | sort -u)"
  [[ -n "${enderecos}" ]] || return 1
  echo "${enderecos}"
}

gerar_diagnostico_dns() {
  local dominio="$1"
  local servidores
  local servidor
  local enderecos
  local status_servidores
  local status_resolucao
  local tipo

  imprimir_secao "DNS"
  echo "Servidores DNS configurados:"
  servidores="$(obter_servidores_dns)"
  status_servidores=$?
  case "${status_servidores}" in
    0)
      while read -r servidor; do
        if validar_ipv4 "${servidor}"; then
          tipo="IPv4 válido"
        elif [[ "${servidor}" == *:* ]]; then
          tipo="IPv6"
        else
          tipo="endereço INVÁLIDO"
        fi
        printf '  %-28s %s\n' "${servidor}" "${tipo}"
      done <<<"${servidores}"
      if [[ "${servidores}" == "127.0.0.53" ]]; then
        echo "  Obs.: 127.0.0.53 é o resolvedor local do systemd-resolved."
      fi
      ;;
    1) echo "  ERRO: nenhum servidor DNS está configurado." ;;
    *) echo "  ERRO: não foi possível ler ${ARQUIVO_RESOLV}." ;;
  esac

  echo
  echo "Teste de resolução de nomes: ${dominio}"
  enderecos="$(resolver_nome "${dominio}")"
  status_resolucao=$?
  case "${status_resolucao}" in
    0)
      echo "  SUCESSO: o nome foi resolvido para:"
      indentar "    " <<<"${enderecos}"
      ;;
    1) echo "  FALHA: não foi possível resolver o nome (falha na resolução DNS)." ;;
    *) echo "  ERRO: '${dominio}' não é um nome de domínio válido." ;;
  esac

  ((status_servidores == 0 && status_resolucao == 0))
}
