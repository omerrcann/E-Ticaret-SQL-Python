# 🛒 SQL & Python E-Ticaret Yönetim Sistemi

Bu proje, **SQL Server** veritabanı ile **Python** programlama dilini entegre eden, transaction güvenliğine sahip bir E-Ticaret yönetim sistemidir.

Proje; ilişkisel veritabanı tasarımı, saklı yordamlar (Stored Procedures), tetikleyiciler (Triggers) ve veri görselleştirme tekniklerini içermektedir.

## 🚀 Özellikler

- **İlişkisel Veritabanı:** Kategoriler, Ürünler, Müşteriler, Siparişler ve Detaylar arasındaki 1-to-Many ve Many-to-Many ilişkiler.
- **İşlem Güvenliği (ACID):** `sp_SiparisVer` prosedürü stok kontrolü, sipariş kaydı ve stok düşümünü tek bir `TRANSACTION` içinde yapar. Hata olursa `TRY/CATCH` ile her şey geri alınır (`ROLLBACK`). Stok satırı `UPDLOCK, HOLDLOCK` ile kilitlendiği için aynı anda gelen iki sipariş aynı stoğu ikişer kez satamaz.
- **Otomatik Stok Yönetimi:** `sp_SiparisIptal` ile sipariş iptal edildiğinde `trg_SiparisDetay_StokIade` **trigger**'ı silinen adetleri stoğa geri ekler. Trigger, tek seferde birden fazla satır silinmesini de doğru işler.
- **Dinamik Raporlama:** SQL Views kullanılarak oluşturulan satış raporları.
- **Veri Görselleştirme:** Python `matplotlib` kütüphanesi ile kategori bazlı ciro grafikleri.

## 🛠️ Kullanılan Teknolojiler

- **Veritabanı:** MS SQL Server (T-SQL)
- **Dil:** Python 3.x
- **Kütüphaneler:** `pyodbc`, `matplotlib`
- **IDE:** PyCharm, SSMS

## 📂 Proje Yapısı

- `database_setup.sql` ➔ Veritabanı tabloları, View, SP ve Trigger'ların kurulum kodları.
- `sp_SiparisVer.py` ➔ Sipariş girişi yapan ve stok kontrolü sağlayan modül.
- `siparis_iptal.py` ➔ Siparişi iptal eden ve stoğu trigger ile geri yükleyen modül.
- `siparis_listele.py` ➔ Geçmiş siparişleri ve toplam ciroyu listeleyen raporlama aracı.
- `grafik_rapor.py` ➔ Satış verilerini analiz edip grafik çizen araç.

## ⚙️ Kurulum

1. **Veritabanını oluşturun:** `database_setup.sql` dosyasını SSMS'te çalıştırın. Tablolar, view, iki stored procedure ve trigger oluşturulur. Ardından birkaç kategori, ürün ve müşteri ekleyin.
2. **Gereksinimleri yükleyin:**
   ```bash
   pip install -r requirements.txt
   ```
3. **Bağlantıyı ayarlayın:** Python dosyalarındaki `server` değişkenini kendi SQL Server örneğinizle değiştirin (ör. `localhost\SQLEXPRESS`). Bilgisayarda *ODBC Driver 17 for SQL Server* kurulu olmalı.
4. **Çalıştırın:**
   ```bash
   python sp_SiparisVer.py     # sipariş ver
   python siparis_iptal.py     # sipariş iptal et (stok iade)
   python siparis_listele.py   # sipariş geçmişi ve ciro
   python grafik_rapor.py      # kategori bazlı ciro grafiği
   ```
