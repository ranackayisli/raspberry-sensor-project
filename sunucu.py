from gpiozero import AngularServo, OutputDevice, Button
from flask import Flask, jsonify, send_from_directory
from flask_cors import CORS
import smbus2, time, os, threading, logging
from datetime import datetime

# Flask istek loglarini sustur
log = logging.getLogger('werkzeug')
log.setLevel(logging.ERROR)

# ===== DONANIM =====
servo = AngularServo(18, min_angle=0, max_angle=180,
                     min_pulse_width=0.0005, max_pulse_width=0.0025)
role  = OutputDevice(17, active_high=True, initial_value=False)
buton = Button(27, pull_up=True, bounce_time=0.05)   # hizli basis icin dusuk

mesafe_sensor = None
try:
    from gpiozero import DistanceSensor
    mesafe_sensor = DistanceSensor(echo=24, trigger=23, max_distance=2)
except Exception:
    pass

def mesafe_oku():
    if mesafe_sensor is None:
        return 0
    try:
        d = round(mesafe_sensor.distance * 100, 1)
        if d >= 195:      # sensor bir sey gormuyor
            return 0
        return d
    except Exception:
        return 0

# ===== BMP180 =====
ADDR = 0x77
bus = smbus2.SMBus(1)
cal = bus.read_i2c_block_data(ADDR, 0xAA, 22)

def s16(i):
    v = (cal[i] << 8) + cal[i+1]
    return v - 65536 if v > 32767 else v

def u16(i):
    return (cal[i] << 8) + cal[i+1]

AC1 = s16(0); AC2 = s16(2); AC3 = s16(4)
AC4 = u16(6); AC5 = u16(8); AC6 = u16(10)
B1 = s16(12); B2 = s16(14); MC = s16(18); MD = s16(20)

def bmp():
    bus.write_byte_data(ADDR, 0xF4, 0x2E); time.sleep(0.005)
    ut = (bus.read_byte_data(ADDR, 0xF6) << 8) + bus.read_byte_data(ADDR, 0xF7)
    bus.write_byte_data(ADDR, 0xF4, 0x34); time.sleep(0.005)
    up = (bus.read_byte_data(ADDR, 0xF6) << 8) + bus.read_byte_data(ADDR, 0xF7)
    x1 = ((ut - AC6) * AC5) >> 15
    x2 = (MC << 11) // (x1 + MD)
    b5 = x1 + x2
    sic = ((b5 + 8) >> 4) / 10.0
    b6 = b5 - 4000
    x1 = (B2 * ((b6 * b6) >> 12)) >> 11
    x2 = (AC2 * b6) >> 11
    x3 = x1 + x2
    b3 = (((AC1 * 4 + x3)) + 2) >> 2
    x1 = (AC3 * b6) >> 13
    x2 = (B1 * ((b6 * b6) >> 12)) >> 16
    x3 = ((x1 + x2) + 2) >> 2
    b4 = (AC4 * (x3 + 32768)) >> 15
    b7 = (up - b3) * 50000
    if b7 < 0x80000000:
        p = (b7 * 2) // b4
    else:
        p = (b7 // b4) * 2
    x1 = (p >> 8) * (p >> 8)
    x1 = (x1 * 3038) >> 16
    x2 = (-7357 * p) >> 16
    p = p + ((x1 + x2 + 3791) >> 4)
    return round(sic, 1), round(p / 100.0, 1)

# ===== VERI DEPOSU =====
kayitlar = []
son_veri = {"olay": "-", "mesafe": 0, "sicaklik": 0, "basinc": 0,
            "zaman": "-", "durum": "KAPALI"}
sistem_acik = False

PI_LOG = "veri_log.csv"
SD_LOG = "/mnt/sdkart/veri_log.csv"
sd_var = os.path.ismount("/mnt/sdkart")

def dosyaya_yaz(satir):
    with open(PI_LOG, "a") as f:
        f.write(satir + "\n")
    if sd_var:
        try:
            with open(SD_LOG, "a") as f:
                f.write(satir + "\n")
        except Exception:
            pass

# ===== BUTON: sistemi ac/kapa (anlik) =====
def buton_bas():
    global sistem_acik, son_veri
    sistem_acik = not sistem_acik
    if sistem_acik:
        son_veri["durum"] = "ACIK"      # durumu HEMEN guncelle
        servo.angle = 90
        role.on()
        print(">>> SISTEM ACILDI")
    else:
        son_veri["durum"] = "KAPALI"
        role.off()
        servo.angle = 0
        print(">>> SISTEM KAPANDI")
    threading.Timer(1.0, servo.detach).start()   # servoyu sustur (bloklamadan)

buton.when_pressed = buton_bas
servo.angle = 0
threading.Timer(1.0, servo.detach).start()

# ===== ARKA PLAN: sistem acikken olc =====
def olcum_dongusu():
    global son_veri
    while True:
        if sistem_acik:
            s, b = bmp()
            d = mesafe_oku()
            z = datetime.now().strftime("%Y-%m-%d %H:%M:%S")
            kayit = {"olay": "OLCUM", "mesafe": d, "sicaklik": s,
                     "basinc": b, "zaman": z, "durum": "ACIK"}
            son_veri = kayit
            kayitlar.append(kayit)
            dosyaya_yaz("%s,%s,%.1f,%.1f,%.1f" % (z, "OLCUM", d, s, b))
        else:
            son_veri["durum"] = "KAPALI"
        time.sleep(1)      # her 1 saniyede bir olc

threading.Thread(target=olcum_dongusu, daemon=True).start()

# ===== WEB SUNUCU =====
app = Flask(__name__)
CORS(app)

@app.route("/servo/<int:aci>")
def servo_ayarla(aci):
    if aci < 0: aci = 0
    if aci > 180: aci = 180
    servo.angle = aci
    threading.Timer(1.0, servo.detach).start()   # 1 sn sonra sustur
    print(">>> Servo web'den ayarlandi:", aci, "derece")
    return jsonify({"ok": True, "aci": aci})

@app.route("/")
def anasayfa():
    return send_from_directory("sensor-web", "index.html")

@app.route("/<path:dosya>")
def statik(dosya):
    return send_from_directory("sensor-web", dosya)

@app.route("/veri")
def veri():
    return jsonify(son_veri)

@app.route("/gecmis")
def gecmis():
    return jsonify(kayitlar)

if __name__ == "__main__":
    print("Sunucu basladi: http://<PI_IP>:5000/  (Buton ile ac/kapa)")
    app.run(host="0.0.0.0", port=5000, threaded=True)
