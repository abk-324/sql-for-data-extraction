from pathlib import Path
import pandas as pd
from sqlalchemy import create_engine, text

DEFAULT_DB = Path(__file__).resolve().parent.parent / "data" / "task2_sales.db"


def get_engine(db_path: str | Path = DEFAULT_DB):
    db_file = Path(db_path)
    db_file.parent.mkdir(parents=True, exist_ok=True)
    return create_engine(f"sqlite:///{db_file}", future=True)


def load_csv_to_table(
    csv_path: str | Path,
    table_name: str = "sales",
    db_path: str | Path = DEFAULT_DB,
    if_exists: str = "replace",
) -> int:
    engine = get_engine(db_path)
    df = pd.read_csv(csv_path)
    df.to_sql(table_name, con=engine, if_exists=if_exists, index=False)
    return len(df)


def run_query(sql: str, db_path: str | Path = DEFAULT_DB, params: dict | None = None) -> pd.DataFrame:
    engine = get_engine(db_path)
    with engine.connect() as conn:
        return pd.read_sql_query(text(sql), con=conn, params=params or {})


def execute_sql_file(sql_file_path: str | Path, db_path: str | Path = DEFAULT_DB) -> None:
    engine = get_engine(db_path)
    sql_text = Path(sql_file_path).read_text(encoding="utf-8")
    statements = [stmt.strip() for stmt in sql_text.split(";") if stmt.strip()]
    with engine.begin() as conn:
        for stmt in statements:
            conn.execute(text(stmt))
