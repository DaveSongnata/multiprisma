#!/usr/bin/env bash
# multiprisma.sh - Wrapper de concorrência para Prisma CLI
# Usa flock (Linux) para garantir execução exclusiva de comandos Prisma.
# Evita corrupção de estado quando múltiplas instâncias do Claude Code
# tentam rodar migrations simultaneamente.

set -euo pipefail

LOCK_FILE="/tmp/logobolt-prisma.lock"
LOCK_TIMEOUT=300  # 5 minutos

# Verificar se estamos dentro de um diretório backend (aceita worktrees e nomes alternativos)
if [[ ! -f "package.json" ]] || [[ ! -d "prisma" ]]; then
  echo "❌ ERRO: multiprisma.sh deve ser executado dentro do diretório do backend (com package.json e prisma/)"
  echo "   Diretório atual: $(pwd)"
  exit 1
fi

if [[ $# -eq 0 ]]; then
  echo "❌ ERRO: Nenhum argumento fornecido."
  echo "   Uso: npm run multiprisma -- <comando_prisma>"
  echo "   Exemplo: npm run multiprisma -- migrate dev --name add_feature"
  exit 1
fi

echo "🔒 Aguardando lock exclusivo (timeout: ${LOCK_TIMEOUT}s)..."

exec 200>"$LOCK_FILE"
if ! flock -w "$LOCK_TIMEOUT" 200; then
  echo "❌ ERRO: Não foi possível obter o lock após ${LOCK_TIMEOUT}s."
  echo "   Outra instância do Prisma ainda está em execução."
  echo "   Lock file: $LOCK_FILE"
  exit 1
fi

echo "✅ Lock adquirido. Executando: npx prisma $*"
npx prisma "$@"
EXIT_CODE=$?

echo "🔓 Lock liberado."
exit $EXIT_CODE
