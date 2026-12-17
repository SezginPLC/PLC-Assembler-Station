# Assembler • CODESYS ve Factory I/O

İki banttan farklı zamanlarda gelen kapak ve tabanı eşleştiren sanal montaj hücresi. CODESYS’teki Structured Text programı iki parçanın konumunu ve kelepçe geri bildirimlerini bekler. Vakumlu tutucu kapağı alır, X ekseninde taşır ve Z ekseninde tabana indirir. Çıkış sensörü önce parçayı görüp sonra boşaldığında sayaç bir artar.

[Demo videosu](demo/Assembler.mp4) · [PLC kaynak kodu](plc/PLC_PRG.st) · [Test kaydı](test/trace.csv)

## Çalıştırma

Windows üzerinde CODESYS V3.5 SP22 Patch 4, ScriptEngine ve Factory I/O 2.5.10 Ultimate ile denendi. CODESYS Simulation içindeki PLC ile sahne arasında [Run.py](plc/Run.py) veri aktarır. Modbus TCP istemcisi bu betiktir. Fiziksel PLC gerekmez.

1. [Sahne dosyasını](factory-io/Assembler_CoDeSys.factoryio) Factory I/O ile aç. **File → Drivers** altında **Modbus TCP/IP Server** seçili, adres `127.0.0.1:502`, Slave ID `1` ve durum **Started** olmalı. Dijital sensörler Inputs, komutlar Coils alanındadır. Eşlemeler sahneye kayıtlıdır.
2. Sahneyi başlangıç durumuna getir ve **Run** düğmesine bas. Zaman ölçeğini 1× bırak.
3. Bu klasörde PowerShell açıp `.\Baslat.ps1` çalıştır. Kurulum konumun farklıysa `.\Baslat.ps1 -Codesys 'D:\CODESYS\Common\CODESYS.exe'` biçiminde yolu belirt.
4. Başlatıcı [Montaj.project](plc/Montaj.project) dosyasını geçici klasöre kopyalar, simülasyonu açar ve ilk taramada bir başlatma darbesi verir. Üç ürün geçince çıkışları sıfırlar ve PLC simülasyonunu kapatır. Tekrar çalıştırmadan önce sahneyi sıfırla. ST programını incelemek için projeyi CODESYS’te aç. [PLCopen XML](plc/Montaj.xml) aynı programın dışa aktarımıdır.

## Çevrim ve test

| Adım | İşlem |
|---|---|
| 5–20 | Konumlandırıcılar, iki bandın beslenmesi, parçaların sıkılması |
| 30–45 | Z inişi, parça algılama, vakum, kapak kelepçesinin açılması ve kaldırma |
| 50–70 | X transferi, tabana indirme, vakumu bırakma ve geri çekilme |
| 75–95 | X dönüşü, taban stoperini kaldırma, tahliye ve sayım |
| 200 | Stop, acil durdurma veya 15 saniyelik adım zaman aşımı. Hata adımı `faultAt` alanına kaydedilir. |

İlk testte üç ürünün çıkış zamanları 16,696 s / 33,243 s / 49,190 s oldu. [İkinci testte](test/trace-02.csv) üçüncü ürün 49,821 s anında çıkış sensörünü geçti. [CSV](test/trace.csv) yalnızca değişimleri içerir. Süreler bilgisayardaki deneyin başından itibaren ölçülmüştür. Giriş ve çıkışlar onaltılık, adım ve sayaç onluk tabandadır. Simülasyon, parçanın çıkışını izler. Birleşim kalitesi için ayrı ölçüm yoktur.

## Sinyaller

| Bit | Discrete Input | Coil |
|---:|---|---|
| 0 | Moving X | Move X |
| 1 | Moving Z | Move Z |
| 2 | Item detected | Grab |
| 3 | Lid at place | Lids conveyor |
| 4 | Lid clamped | Clamp lid |
| 5 | Pos. at limit (lids) | Pos. raise (lids), kullanılmıyor |
| 6 | Base at place | Bases conveyor |
| 7 | Base clamped | Clamp base |
| 8 | Pos. at limit (bases) | Pos. raise (bases) |
| 9 | Part leaving | Start light |
| 10 | Start | Reset light |
| 11 | Reset | Stop light |
| 12 | Stop (NC) | |
| 13 | Emergency stop (NC) | |
| 14 | Auto, demo modunda kullanılmıyor | |
| 15 | FACTORY I/O (Running) | |

Holding Register 0, ürün sayacıdır. Bu uygulama yalnızca sanal hücre içindir. Stop veya zaman aşımı sonrası sahneyi durdurup sıfırla ve başlatıcıyı yeniden çalıştır.

Sahne, Real Games’in [Factory I/O Assembler](https://docs.factoryio.com/manual/scenes/assembler/) örneğinden kaydedildi. [Modbus sürücü belgesi](https://docs.factoryio.com/manual/drivers/modbus-server/)

