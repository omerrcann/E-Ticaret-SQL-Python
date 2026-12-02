import pyodbc

server = r'Omer\SQLEXPRESS'
database = 'ETicaretDB'

conn_str = (
    f'DRIVER={{ODBC Driver 17 for SQL Server}};'
    f'SERVER={server};'
    f'DATABASE={database};'
    f'Trusted_Connection=yes;'
)

try:
    with pyodbc.connect(conn_str) as conn:
        cursor = conn.cursor()
        siparis_id = int(input("İptal edilecek Sipariş ID: "))

        # Detaylar silinirken trg_SiparisDetay_StokIade trigger'ı stoğu geri ekler.
        cursor.execute("EXEC sp_SiparisIptal @SiparisID=?", (siparis_id,))
        conn.commit()
        print(f"✅ Sipariş #{siparis_id} iptal edildi, stok iade edildi.")

except ValueError:
    print("❌ HATA: Sipariş ID sayı olmalı.")
except pyodbc.Error as ex:
    print(f"❌ SQL HATASI: {ex}")
