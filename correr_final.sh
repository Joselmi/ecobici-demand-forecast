#!/bin/bash
# Corre en orden los notebooks que faltan para la versión final del proyecto.
# Uso (desde la carpeta del proyecto, con la computadora conectada a la corriente):
#     caffeinate -i bash correr_final.sh
# Cada notebook se guarda ya ejecutado en notebooks/ejecutados/ y su bitácora en logs/.
# Si uno falla, el script sigue con el siguiente y al final dice cuáles fallaron.

cd "$(dirname "$0")/notebooks" || exit 1
mkdir -p ejecutados ../logs

if ! command -v jupyter >/dev/null 2>&1; then
  echo "No encuentro 'jupyter'. Instala con:  pip install nbconvert ipykernel   y vuelve a correr."
  exit 1
fi

FALLARON=""
correr() {   # correr <notebook sin .ipynb> <etiqueta de bitácora> [VAR=valor ...]
  local nb="$1" tag="$2"; shift 2
  if [ -f "ejecutados/${nb}_${tag}.ipynb" ] && [ "$FORZAR" != "1" ]; then
    echo "[$(date '+%H:%M:%S')] Ya existe ejecutados/${nb}_${tag}.ipynb: me lo salto (usa FORZAR=1 para repetirlo)"
    return
  fi
  echo "[$(date '+%H:%M:%S')] Empieza $nb ($tag)"
  if env "$@" jupyter nbconvert --to notebook --execute "$nb.ipynb" \
       --output-dir ejecutados --output "${nb}_${tag}.ipynb" \
       --ExecutePreprocessor.timeout=-1 > "../logs/${nb}_${tag}.log" 2>&1; then
    echo "[$(date '+%H:%M:%S')] Terminó $nb ($tag)"
  else
    echo "[$(date '+%H:%M:%S')] FALLÓ $nb ($tag). Revisa logs/${nb}_${tag}.log"
    FALLARON="$FALLARON $nb($tag)"
  fi
}

# 1. Estaciones críticas (diagnóstico y modelo específico)
correr 09_estaciones_criticas final X=1

# 2. Sesgo por hora, mes por mes (REHACER=1 ignora el CSV viejo, que solo tenía mayo de una prueba)
correr 10_sesgo_por_hora_mes final REHACER=1

# 3. Semana de prueba. Ensayo con septiembre (21 al 27), que siempre se puede correr
correr 11_ultima_semana ensayo_sep INICIO_PRUEBA=2026-09-21 CORTE_CONGELADO=2026-08-31 ETIQUETA=ensayo_sep

# 3b. Un modelo propio por estación crítica (unos minutos; ya no hace falta el ensayo para correrlo)
correr 13_modelo_por_estacion_critica final

# 4. Semana real de octubre (19 al 25), solo si ya está el archivo del mes
if [ -f ../data/raw/2026-10.csv ]; then
  correr 11_ultima_semana oct INICIO_PRUEBA=2026-10-19 CORTE_CONGELADO=2026-09-30 ETIQUETA=oct
else
  echo "No está data/raw/2026-10.csv: me salto la semana de octubre. Cuando lo tengas corre:"
  echo "  cd notebooks && jupyter nbconvert --to notebook --execute 11_ultima_semana.ipynb --output-dir ejecutados --output 11_ultima_semana_oct.ipynb"
fi

echo
if [ -z "$FALLARON" ]; then echo "Todo terminó bien."; else echo "Fallaron:$FALLARON"; fi
