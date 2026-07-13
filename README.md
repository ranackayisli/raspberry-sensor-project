# Raspberry Pi Sensör Projesi

Raspberry Pi 3 ile sensör verilerini toplayan, web ve mobil arayüzde gösteren proje.

## Donanım
- Raspberry Pi 3
- BMP180 (sıcaklık/basınç sensörü)
- HC-SR04 (mesafe sensörü)
- SG90 Servo motor
- Röle modülü
- Joystick butonu
- SPI SD kart modülü

## Yazılım
- `sunucu.py` — Flask sunucu, sensörleri okur, veri yayınlar
- `sensor-web/` — Web arayüzü (HTML/CSS/JS)
- `sensor_app/` — Flutter mobil uygulama (iOS)

## Özellikler
- Butona basınca sistem açılır/kapanır
- Sistem açıkken her saniye ölçüm yapar
- Veriler hem Pi'ye hem SD karta kaydedilir
- Web ve mobilde canlı grafik ve tablo
- Web'den servo açısı kontrolü (0-180°)

## Çalıştırma
```bash
python3 sunucu.py
```
Tarayıcıda: `http://<PI_IP>:5000/`
