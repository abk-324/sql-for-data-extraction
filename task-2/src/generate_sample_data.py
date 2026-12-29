from pathlib import Path
import random
import pandas as pd


def main():
    random.seed(42)
    out_dir = Path(__file__).resolve().parent.parent / "data"
    out_dir.mkdir(parents=True, exist_ok=True)

    products = [
        (1, "Laptop Pro 14", "Electronics", 1200.0),
        (2, "Wireless Mouse", "Accessories", 35.0),
        (3, "Mechanical Keyboard", "Accessories", 95.0),
        (4, "USB-C Hub", "Accessories", 55.0),
        (5, "Monitor 27 4K", "Electronics", 420.0),
        (6, "Desk Lamp", "Home Office", 60.0),
        (7, "Webcam HD", "Electronics", 85.0),
    ]
    regions = ["North", "South", "East", "West"]
    statuses = ["completed", "completed", "completed", "completed", "cancelled"]

    rows = []
    for order_id in range(1001, 1251):
        month = random.randint(1, 6)
        day = random.randint(1, 28)
        order_date = f"2026-{month:02d}-{day:02d}"
        customer_id = random.randint(1, 80)
        region = regions[customer_id % len(regions)]
        status = random.choice(statuses)

        for _ in range(random.randint(1, 3)):
            pid, pname, category, price = random.choice(products)
            qty = random.randint(1, 5)
            rows.append({
                "order_id": order_id,
                "order_date": order_date,
                "customer_id": customer_id,
                "region": region,
                "status": status,
                "product_id": pid,
                "product_name": pname,
                "category": category,
                "quantity": qty,
                "unit_price": price,
            })

    out_path = out_dir / "sales_data.csv"
    df = pd.DataFrame(rows)
    df.to_csv(out_path, index=False)
    print(f"Saved {len(df)} rows to {out_path}")


if __name__ == "__main__":
    main()
