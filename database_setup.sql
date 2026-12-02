CREATE DATABASE ETicaretDB;
GO
USE ETicaretDB;
GO

-- 1. TABLOLAR
CREATE TABLE Kategoriler (
	KategoriID INT PRIMARY KEY IDENTITY(1,1),
	KategoriAdi NVARCHAR(50) NOT NULL
);

CREATE TABLE Musteriler (
	MusteriID INT PRIMARY KEY IDENTITY(1,1),
	Ad NVARCHAR(50) NOT NULL,
	Soyad NVARCHAR(50) NOT NULL,
	Sehir NVARCHAR(50) NULL,
	KayitTarihi DATETIME DEFAULT GETDATE()
);

CREATE TABLE Urunler (
	UrunID INT PRIMARY KEY IDENTITY(1,1),
	UrunAdi NVARCHAR(100) NOT NULL,
	Fiyat DECIMAL(18,2) NOT NULL,
	Stok INT DEFAULT 0,
	KategoriID INT,
	CONSTRAINT FK_Urunler_Kategoriler FOREIGN KEY (KategoriID) REFERENCES Kategoriler(KategoriID)
);

CREATE TABLE Siparisler (
    SiparisID INT PRIMARY KEY IDENTITY(1,1),
    MusteriID INT NOT NULL,
    SiparisTarihi DATETIME DEFAULT GETDATE(),
    CONSTRAINT FK_Siparisler_Musteriler FOREIGN KEY (MusteriID) REFERENCES Musteriler(MusteriID)
);

CREATE TABLE SiparisDetay (
    DetayID INT PRIMARY KEY IDENTITY(1,1),
    SiparisID INT NOT NULL,
    UrunID INT NOT NULL,
    Adet INT DEFAULT 1,
    SatisFiyati DECIMAL(18, 2) NOT NULL,
    CONSTRAINT FK_Detay_Siparisler FOREIGN KEY (SiparisID) REFERENCES Siparisler(SiparisID),
    CONSTRAINT FK_Detay_Urunler FOREIGN KEY (UrunID) REFERENCES Urunler(UrunID)
);
GO

-- 2. VIEW OLUŞTURMA
CREATE VIEW vw_SatisRaporu AS
SELECT
    S.SiparisID, M.Ad + ' ' + M.Soyad AS Musteri, M.Sehir,
    K.KategoriAdi, U.UrunAdi, SD.Adet, SD.SatisFiyati,
    (SD.Adet * SD.SatisFiyati) AS ToplamTutar, S.SiparisTarihi
FROM Siparisler S
INNER JOIN Musteriler M ON S.MusteriID = M.MusteriID
INNER JOIN SiparisDetay SD ON S.SiparisID = SD.SiparisID
INNER JOIN Urunler U ON SD.UrunID = U.UrunID
INNER JOIN Kategoriler K ON U.KategoriID = K.KategoriID;
GO

-- 3. STORED PROCEDURE: SİPARİŞ VER
-- Stok kontrolü, sipariş kaydı ve stok düşümü tek bir transaction içinde yapılır.
-- UPDLOCK/HOLDLOCK: iki eşzamanlı sipariş aynı stoğu aynı anda okuyup ikisi de
-- "yeterli" sanmasın diye satır, transaction bitene kadar kilitlenir.
CREATE PROCEDURE sp_SiparisVer
    @MusteriID INT, @UrunID INT, @Adet INT
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;  -- herhangi bir hata transaction'ı otomatik geri alır

    IF @Adet IS NULL OR @Adet <= 0
        THROW 51001, 'Adet sıfırdan büyük olmalı.', 1;

    BEGIN TRY
        BEGIN TRANSACTION;

        DECLARE @GuncelFiyat DECIMAL(18,2);
        DECLARE @MevcutStok INT;

        SELECT @GuncelFiyat = Fiyat, @MevcutStok = Stok
        FROM Urunler WITH (UPDLOCK, HOLDLOCK)
        WHERE UrunID = @UrunID;

        IF @MevcutStok IS NULL
            THROW 51002, 'Ürün bulunamadı.', 1;

        IF @MevcutStok < @Adet
            THROW 51000, 'Yetersiz Stok! Sipariş oluşturulmadı.', 1;

        INSERT INTO Siparisler (MusteriID, SiparisTarihi) VALUES (@MusteriID, GETDATE());
        DECLARE @YeniSiparisID INT = SCOPE_IDENTITY();

        INSERT INTO SiparisDetay (SiparisID, UrunID, Adet, SatisFiyati)
        VALUES (@YeniSiparisID, @UrunID, @Adet, @GuncelFiyat);

        UPDATE Urunler SET Stok = Stok - @Adet WHERE UrunID = @UrunID;

        COMMIT TRANSACTION;
        SELECT @YeniSiparisID AS SiparisID;
    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
        THROW;  -- hatayı çağıran uygulamaya ilet
    END CATCH
END;
GO

-- 4. TRIGGER: SİPARİŞ İPTALİNDE STOK İADESİ
-- SiparisDetay'dan satır silindiğinde (sipariş iptali) adetler stoğa geri eklenir.
-- "deleted" sanal tablosu birden fazla satır içerebilir, bu yüzden GROUP BY ile toplanır.
CREATE TRIGGER trg_SiparisDetay_StokIade
ON SiparisDetay
AFTER DELETE
AS
BEGIN
    SET NOCOUNT ON;
    UPDATE U
    SET U.Stok = U.Stok + D.ToplamAdet
    FROM Urunler U
    INNER JOIN (
        SELECT UrunID, SUM(Adet) AS ToplamAdet
        FROM deleted
        GROUP BY UrunID
    ) D ON D.UrunID = U.UrunID;
END;
GO

-- 5. STORED PROCEDURE: SİPARİŞ İPTAL
-- Detaylar silinince trigger stoğu iade eder; ardından sipariş başlığı silinir.
CREATE PROCEDURE sp_SiparisIptal
    @SiparisID INT
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    BEGIN TRY
        BEGIN TRANSACTION;

        IF NOT EXISTS (SELECT 1 FROM Siparisler WHERE SiparisID = @SiparisID)
            THROW 51003, 'Sipariş bulunamadı.', 1;

        DELETE FROM SiparisDetay WHERE SiparisID = @SiparisID;  -- trigger burada çalışır
        DELETE FROM Siparisler   WHERE SiparisID = @SiparisID;

        COMMIT TRANSACTION;
    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
        THROW;
    END CATCH
END;
GO
