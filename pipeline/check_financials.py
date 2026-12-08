"""Cuadra el estado de resultados de dbt contra la vista del partner XBXP_DASHBOARD_EDORESULTADOS de SAP (guía, B.4).

Uso (desde pipeline/):
    python check_financials.py                    # FASA, contra el dataset marts (prod)
    python check_financials.py --dataset dev_marts
    python check_financials.py --detail           # además, lista las cuentas que no cuadran

Compara por mes y cuenta, en moneda local y en USD. La vista solo existe en FASA_PROD. Signos: la vista da Saldo_MXP como
debe - haber y Saldo_USD como haber - debe; dbt usa haber - debe en ambos (signo de presentación).
HANA está en vivo y BigQuery tiene la carga de las 05:00: de la vista solo se toman los asientos con TransId hasta el
mayor ya cargado (los asientos nuevos llevan TransId consecutivo). Sale con código 1 si algún mes no cuadra.
"""

import argparse
import sys
from collections import defaultdict
from decimal import Decimal

import sqlalchemy as sa

from check_counts import bigquery_client
from hana_pipeline import dataset_name, hana_credentials, hana_schema

TOLERANCE = Decimal("0.01")


def main(dataset: str, detail: bool) -> int:
    entity = "fasa"
    schema = hana_schema(entity)

    # Solo los asientos que ya estaban en la última carga (TransId consecutivo): lo capturado después no cuenta
    bq = bigquery_client()
    max_trans_id = list(bq.query(f"SELECT MAX(trans_id) AS t FROM `{dataset_name(entity)}.ojdt`").result())[0].t

    engine = sa.create_engine(hana_credentials(entity).to_url())
    with engine.connect() as conn:
        rows = conn.execute(sa.text(
            f'SELECT YEAR("Fecha_Contabilizacion") AS y, MONTH("Fecha_Contabilizacion") AS m, "Codigo_Cuenta" AS a, '
            f'SUM("Saldo_MXP") AS mxp, SUM("Saldo_USD") AS usd '
            f'FROM "{schema}"."XBXP_DASHBOARD_EDORESULTADOS" WHERE "Numero_Asiento" <= :max_id '
            f'GROUP BY YEAR("Fecha_Contabilizacion"), MONTH("Fecha_Contabilizacion"), "Codigo_Cuenta"'
        ), {"max_id": max_trans_id}).fetchall()
    sap = {(f"{r.y:04d}-{r.m:02d}", r.a): (-Decimal(r.mxp or 0), Decimal(r.usd or 0)) for r in rows}

    query = (f"SELECT FORMAT_DATE('%Y-%m', posting_month) AS ym, account_code AS a, amount_local, amount_usd "
             f"FROM `{dataset}.fct_income_statement_monthly` WHERE entity = 'FASA'")
    dbt = {(r.ym, r.a): (Decimal(r.amount_local), Decimal(r.amount_usd)) for r in bq.query(query).result()}

    months = defaultdict(lambda: {"accounts": 0, "bad": [], "sap_local": Decimal(0), "dbt_local": Decimal(0)})
    for key in sorted(set(sap) | set(dbt)):
        s = sap.get(key, (Decimal(0), Decimal(0)))
        d = dbt.get(key, (Decimal(0), Decimal(0)))
        mo = months[key[0]]
        mo["accounts"] += 1
        mo["sap_local"] += s[0]
        mo["dbt_local"] += d[0]
        if abs(s[0] - d[0]) > TOLERANCE or abs(s[1] - d[1]) > TOLERANCE:
            mo["bad"].append((key[1], s, d))

    bad_months = 0
    print(f"Estado de resultados FASA: vista {schema}.XBXP_DASHBOARD_EDORESULTADOS contra {dataset}.fct_income_statement_monthly")
    print(f"(asientos de SAP hasta TransId {max_trans_id}, el último cargado a BigQuery)")
    print(f"{'mes':<8} {'cuentas':>8} {'no cuadran':>11}  resultado")
    for ym, mo in sorted(months.items()):
        ok = not mo["bad"]
        bad_months += not ok
        print(f"{ym:<8} {mo['accounts']:>8} {len(mo['bad']):>11}  {'OK' if ok else 'NO CUADRA'}")
        if detail:
            for account, s, d in mo["bad"]:
                print(f"         {account}  local SAP {s[0]:,.2f} dbt {d[0]:,.2f}  USD SAP {s[1]:,.2f} dbt {d[1]:,.2f}")
    print(f"\n{len(months) - bad_months} de {len(months)} meses cuadran.")
    return 1 if bad_months else 0


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("--dataset", default="marts", help="dataset de BigQuery con los marts (marts o dev_marts)")
    parser.add_argument("--detail", action="store_true", help="lista las cuentas que no cuadran")
    args = parser.parse_args()
    sys.exit(main(args.dataset, args.detail))
