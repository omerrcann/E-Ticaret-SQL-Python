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

        print("--- 🛒 SİPARİŞ SİSTEMİ ---")
        musteri_id = int(input("Müşteri ID (Örn: 1): "))
        urun_id = int(input("Ürün ID (1-Laptop, 2-Mouse, 3-Kot, 4-SQL Kitap): "))
        adet = int(input("Kaç Adet?: "))

        print("\nİşlem gönderiliyor...")
        # Stok kontrolü, sipariş kaydı ve stok düşümü SQL tarafında tek transaction'da yapılıyor.
        cursor.execute("EXEC sp_SiparisVer @MusteriID=?, @UrunID=?, @Adet=?", (musteri_id, urun_id, adet))
        siparis_id = cursor.fetchone()[0]
        conn.commit()

        print(f"✅ Sipariş #{siparis_id} başarıyla oluşturuldu!")

        cursor.execute("SELECT UrunAdi, Stok FROM Urunler WHERE UrunID = ?", (urun_id,))
        urun_adi, stok = cursor.fetchone()
        print(f"🔍 Güncel stok -> Ürün: {urun_adi} | Kalan Stok: {stok}")

except ValueError:
    print("❌ HATA: ID ve adet sayı olmalı.")
except pyodbc.Error as ex:
    # Yetersiz stok gibi durumlarda prosedür THROW ile hata döner ve transaction geri alınır.
    print(f"❌ SQL HATASI: {ex}")
