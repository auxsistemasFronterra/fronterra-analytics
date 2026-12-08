"""Prueba la conexión al SQL Server de costeo de maquila y lista lo que el usuario puede ver.

Uso (desde pipeline/):
    python check_sqlserver.py            # versión, bases visibles y tablas de la base configurada (con número de filas)

Lee [sources.maquila.credentials] de .dlt/secrets.toml (ver secrets.toml.example). No modifica nada: solo consultas
de catálogo (sys.databases, sys.tables, sys.partitions).
"""

import sys

import dlt
import sqlalchemy as sa
from dlt.sources.credentials import ConnectionStringCredentials


def main() -> int:
    if dlt.secrets.get("sources.maquila.credentials") is None:
        print("Falta [sources.maquila.credentials] en .dlt/secrets.toml (ver secrets.toml.example).")
        return 1
    creds = dlt.secrets.get("sources.maquila.credentials", ConnectionStringCredentials)
    engine = sa.create_engine(creds.to_url(), connect_args={"timeout": 15})
    with engine.connect() as conn:
        print(conn.execute(sa.text("SELECT @@VERSION")).scalar().splitlines()[0])
        print(f"Usuario: {conn.execute(sa.text('SELECT SUSER_SNAME()')).scalar()}  "
              f"Base actual: {conn.execute(sa.text('SELECT DB_NAME()')).scalar()}")
        print("\nBases visibles:")
        for (name,) in conn.execute(sa.text("SELECT name FROM sys.databases WHERE HAS_DBACCESS(name) = 1 ORDER BY name")):
            print(f"  {name}")
        rows = conn.execute(sa.text(
            "SELECT s.name AS esquema, t.name AS tabla, SUM(p.rows) AS filas "
            "FROM sys.tables t JOIN sys.schemas s ON s.schema_id = t.schema_id "
            "JOIN sys.partitions p ON p.object_id = t.object_id AND p.index_id IN (0, 1) "
            "GROUP BY s.name, t.name ORDER BY s.name, t.name")).fetchall()
        print(f"\nTablas de la base actual ({len(rows)}):")
        for r in rows:
            print(f"  {r.esquema}.{r.tabla:<40} {r.filas:>12,}")
    return 0


if __name__ == "__main__":
    sys.exit(main())
