#!/bin/bash

set -o nounset
set -o pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
readonly SCRIPT_DIR

readonly APP_TITULO="Diagnóstico de Rede"
readonly DIR_LIB="${SCRIPT_DIR}/lib"
readonly DIR_RELATORIOS="${SCRIPT_DIR}/relatorios"
readonly ARQUIVO_RESOLV="/etc/resolv.conf"
readonly DESTINO_EXTERNO_PADRAO="8.8.8.8"
readonly DOMINIO_TESTE_PADRAO="www.google.com"
readonly PING_QUANTIDADE=3
readonly PING_TIMEOUT=2
readonly DNS_TIMEOUT=5
readonly -a DEPENDENCIAS=(yad ip ping getent awk timeout date)
readonly -a MODULOS=(utils validacao interfaces enderecamento roteamento
  dns conectividade relatorio gui)

verificar_modulos() {
  local modulo
  local faltando=0
  for modulo in "${MODULOS[@]}"; do
    if [[ ! -r "${DIR_LIB}/${modulo}.sh" ]]; then
      echo "ERRO: não foi possível ler o módulo ${DIR_LIB}/${modulo}.sh" >&2
      faltando=1
    fi
  done
  return "${faltando}"
}

main() {
  local destino_externo="${DESTINO_EXTERNO_PADRAO}"
  local dominio_teste="${DOMINIO_TESTE_PADRAO}"
  local opcao
  local novos_valores

  verificar_ambiente_grafico || return 1
  verificar_dependencias || return 1

  while true; do
    if ! opcao="$(exibir_menu_principal "${destino_externo}" \
      "${dominio_teste}")"; then
      break
    fi

    case "${opcao}" in
      1) acao_interfaces ;;
      2) acao_enderecamento ;;
      3) acao_roteamento ;;
      4) acao_dns "${dominio_teste}" ;;
      5) acao_conectividade "${destino_externo}" ;;
      6) acao_validar_entrada ;;
      7) acao_relatorio "${destino_externo}" "${dominio_teste}" ;;
      8)
        if novos_valores="$(acao_configurar_destinos "${destino_externo}" \
          "${dominio_teste}")"; then
          IFS='|' read -r destino_externo dominio_teste <<<"${novos_valores}"
        fi
        ;;
      *) ;;
    esac
  done
  return 0
}

verificar_modulos || exit 1

source "${DIR_LIB}/utils.sh"
source "${DIR_LIB}/validacao.sh"
source "${DIR_LIB}/interfaces.sh"
source "${DIR_LIB}/enderecamento.sh"
source "${DIR_LIB}/roteamento.sh"
source "${DIR_LIB}/dns.sh"
source "${DIR_LIB}/conectividade.sh"
source "${DIR_LIB}/relatorio.sh"
source "${DIR_LIB}/gui.sh"

main "$@"
