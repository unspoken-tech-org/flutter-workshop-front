#!/usr/bin/env bash
# Testes offline do check-ids.sh (WORKS-119, Passo 3).
#
# Fixtures sintéticas em mktemp -d: front Flutter falso (Semantics estático,
# dinâmico, prefixo/composição e helper local) e testes Patrol falsos com
# literais, templates, consts locais, regex e id órfão. Nada de Flutter, banco
# ou stack — o script só lê arquivos.
set -uo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
CHECK="$SCRIPT_DIR/check-ids.sh"
TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT

fails=0

check() { # <descrição> <esperado> <obtido>
  if [[ "$2" == "$3" ]]; then
    echo "ok   $1"
  else
    echo "FAIL $1: esperado '$2', obtido '$3'"
    fails=$((fails + 1))
  fi
}

check_rc() { # <descrição> <rc-esperado> <rc-obtido>
  if [[ "$2" == "$3" ]]; then
    echo "ok   $1 (rc=$3)"
  else
    echo "FAIL $1: esperado rc=$2, obtido rc=$3"
    fails=$((fails + 1))
  fi
}

check_has() { # <descrição> <trecho> <arquivo>
  if grep -qF -- "$2" "$3"; then
    echo "ok   $1"
  else
    echo "FAIL $1: '$2' não encontrado"
    sed 's/^/     | /' "$3"
    fails=$((fails + 1))
  fi
}

check_lacks() { # <descrição> <trecho> <arquivo>
  if grep -qF -- "$2" "$3"; then
    echo "FAIL $1: '$2' não deveria aparecer"
    sed 's/^/     | /' "$3"
    fails=$((fails + 1))
  else
    echo "ok   $1"
  fi
}

front() { # <caso> <relativo>: escreve um .dart fictício em lib/ (via stdin)
  mkdir -p "$TMP/$1/lib/$(dirname "$2")"
  cat >"$TMP/$1/lib/$2"
}

patrol() { # <caso> <relativo>: escreve um .dart fictício em patrol_test/
  mkdir -p "$TMP/$1/patrol_test/$(dirname "$2")"
  cat >"$TMP/$1/patrol_test/$2"
}

# --- Caso 1: estático, dinâmico, regex e aliases de helper passam ---------------
front c1 pages/cards.dart <<'DART'
class Cards extends StatelessWidget {
  final String customerId;
  final String statusName;

  const Cards({required this.customerId, required this.statusName});

  Widget build(BuildContext context) => Semantics(
    identifier: 'customersList.searchField',
    child: Semantics(
      identifier: 'customersList.card.${customerId}',
      child: Semantics(
        identifier:
            'orderDetails.status.${statusName}',
        child: const SizedBox(),
      ),
    ),
  );
}
DART

patrol c1 base/search_test.dart <<'DART'
import '../support/app_tester.dart';

void main() {
  appTest('search', (app) async {
    await app.see(app.id('customersList.searchField'));
    await app.byId('customersList.searchField');
    await app.tapId('customersList.card.1');
    await app.see(app.id('orderDetails.status.ready'));
    await app.see(app.id(RegExp(r'^orderDetails\.status\.')));
  });
}
DART

OUT1="$TMP/c1.out"
bash "$CHECK" --front-dir "$TMP/c1" >"$OUT1" 2>&1
check_rc "Caso 1: referências válidas passam" 0 "$?"
check_has "Caso 1: índice tem 3 identificadores" \
  "OK: índice de Semantics: 3 identificador(es) em 1 arquivo(s) Dart" "$OUT1"
check_has "Caso 1: 5 referências auditadas" \
  "OK: 5 referência(s) de id auditada(s) em 1 arquivo(s) de patrol_test" "$OUT1"
check_lacks "Caso 1: sem FAIL" "FAIL" "$OUT1"

# --- Caso 2: composição de prefixo, helper local e const resolution --------------
front c2 pages/dialog_status.dart <<'DART'
class DialogStatus extends StatelessWidget {
  final String semanticsPrefix;

  const DialogStatus({required this.semanticsPrefix});

  Widget build(BuildContext context) => Semantics(
    identifier: '$semanticsPrefix.close',
    child: Semantics(
      identifier: '$semanticsPrefix.confirm',
      child: const SizedBox(),
    ),
  );
}
DART

front c2 pages/messages_card.dart <<'DART'
class MessagesCard extends StatelessWidget {
  final String customerId;

  const MessagesCard({required this.customerId});

  String get _key => 'SERVICE_ORDER_CREATED';
  String _identifier(String element) => 'settings.messages.$_key.$element';

  Widget build(BuildContext context) => Column(children: [
    const DialogStatus(semanticsPrefix: 'dialog.restoreDialog'),
    Semantics(
      identifier: 'customersList.card.${customerId}',
      child: Semantics(
        semanticsIdentifier: _identifier('body'),
        child: const SizedBox(),
      ),
    ),
  ]);
}
DART

patrol c2 base/messages_test.dart <<'DART'
const _created = 'settings.messages.SERVICE_ORDER_CREATED';

void main() {
  appTest('messages', (app) async {
    const ready = 'dialog.restoreDialog';
    await app.see(app.id('$ready.close'));
    await app.tapId('$ready.confirm');
    const body = '$_created.body';
    await app.see(app.id(body));
    await app.see(app.id('customersList.card.${customerId}'));
    await app.see(app.id(RegExp(r'^customersList\.card\.')));
  });
}
DART

OUT2="$TMP/c2.out"
bash "$CHECK" --front-dir "$TMP/c2" >"$OUT2" 2>&1
check_rc "Caso 2: compostos, helper local e consts passam" 0 "$?"
check_has "Caso 2: 5 referências auditadas" \
  "OK: 5 referência(s) de id auditada(s) em 1 arquivo(s) de patrol_test" "$OUT2"

# --- Caso 3: id órfão (estático, composto, const, sufixo extra e regex) ---------
mkdir -p "$TMP/c3"
cp -R "$TMP/c2/lib" "$TMP/c3/lib"
patrol c3 base/broken_test.dart <<'DART'
const _created = 'settings.messages.SERVICE_ORDER_CREATED';
const missing = 'dialog.restoreDialog.naoExiste';

void main() {
  appTest('broken', (app) async {
    await app.see(app.id('dialog.restoreDialog.naoExiste'));
    await app.tapId('$_created.naoExiste');
    await app.see(app.id(missing));
    await app.see(app.id('customersList.card.1.extra'));
    await app.see(app.id(RegExp(r'^naoExiste\.')));
    await app.see(app.id(RegExp(r'bad.[unclosed')));
  });
}
DART

OUT3="$TMP/c3.out"
bash "$CHECK" --front-dir "$TMP/c3" >"$OUT3" 2>&1
check_rc "Caso 3: id órfão falha (exit 1)" 1 "$?"
check_has "Caso 3: aponta arquivo:linha + id estático" \
  "FAIL patrol_test/base/broken_test.dart:6: id 'dialog.restoreDialog.naoExiste' não encontrado em $TMP/c3/lib" "$OUT3"
check_has "Caso 3: aponta id resolvido de const" \
  "FAIL patrol_test/base/broken_test.dart:7: id 'settings.messages.SERVICE_ORDER_CREATED.naoExiste' não encontrado" "$OUT3"
check_has "Caso 3: aponta id resolvido via variável" \
  "FAIL patrol_test/base/broken_test.dart:8: id 'dialog.restoreDialog.naoExiste' não encontrado" "$OUT3"
check_has "Caso 3: rejeita sufixo extra no card dinâmico" \
  "FAIL patrol_test/base/broken_test.dart:9: id 'customersList.card.1.extra' não encontrado" "$OUT3"
check_has "Caso 3: rejeita regex sem id correspondente" \
  "FAIL patrol_test/base/broken_test.dart:10: id '^naoExiste\\.' não encontrado" "$OUT3"
check_has "Caso 3: trata regex inválida como missing" \
  "FAIL patrol_test/base/broken_test.dart:11: id 'bad.[unclosed' não encontrado" "$OUT3"
check_has "Caso 3: resumo marca FAIL" "FAIL: 6 referência(s)" "$OUT3"
check_has "Caso 3: orienta a correção" "Como corrigir:" "$OUT3"
check_lacks "Caso 3: regex inválida sem Traceback" "Traceback" "$OUT3"

# --- Caso 4: erros de uso/diretório saem com exit 2 ------------------------------
mkdir -p "$TMP/c4/lib" "$TMP/c4/patrol_test/base"
patrol c4 base/ok_test.dart <<'DART'
void main() {
  appTest('ok', (app) async {
    await app.see(app.id('qualquer.id'));
  });
}
DART
OUT4="$TMP/c4.out"
bash "$CHECK" --front-dir "$TMP/c4" >"$OUT4" 2>&1
check_rc "Caso 4: lib sem .dart falha (exit 2)" 2 "$?"
check_has "Caso 4: mensagem orienta --front-dir" "nenhum .dart em" "$OUT4"

front c5 pages/ok.dart <<'DART'
Semantics(identifier: 'qualquer.id');
DART
OUT5="$TMP/c5.out"
bash "$CHECK" --front-dir "$TMP/c5" >"$OUT5" 2>&1
check_rc "Caso 5: diretório de testes ausente falha (exit 2)" 2 "$?"
check_has "Caso 5: mensagem de testes ausente" "diretório de testes ausente" "$OUT5"

OUT6="$TMP/c6.out"
bash "$CHECK" --flag-desconhecida >"$OUT6" 2>&1
check_rc "Caso 6: flag desconhecida falha (exit 2)" 2 "$?"
check_has "Caso 6: mostra uso" "Uso: check-ids.sh" "$OUT6"

if (( fails > 0 )); then
  echo "test-check-ids.sh: $fails falha(s)"
  exit 1
fi
echo "test-check-ids.sh: OK"
