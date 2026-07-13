let grafik = null;
let sonDurum = "";

// Sadece kartları günceller (grafiğe dokunmaz)
function guncelleKartlar(veri) {
  document.getElementById("durum").textContent = veri.durum;
  document.getElementById("mesafe").textContent = veri.mesafe >= 0 ? veri.mesafe : "-";
  document.getElementById("sicaklik").textContent = veri.sicaklik;
  document.getElementById("basinc").textContent = veri.basinc;
  document.getElementById("zaman").textContent = veri.zaman;
  const kartDurum = document.getElementById("kart-durum");
  kartDurum.className = "kart " + (veri.durum === "ACIK" ? "durum-acik" : "durum-kapali");
}

// Tam yenileme: kartlar + grafik
async function yenile() {
  const veri = await sonVeriGetir();
  const gecmis = await gecmisGetir();

  if (!veri) {
    alert("Pi'ye bağlanılamadı. Sunucu çalışıyor mu? IP doğru mu?");
    return;
  }

  guncelleKartlar(veri);
  grafikCiz(gecmis);
}

function grafikCiz(gecmis) {
  const etiketler = gecmis.map(k => k.zaman.split(" ")[1] || k.zaman);
  const mesafeler = gecmis.map(k => k.mesafe >= 0 ? k.mesafe : null);
  const sicakliklar = gecmis.map(k => k.sicaklik);
  const basinclar = gecmis.map(k => k.basinc);

  const veriSetleri = {
    labels: etiketler,
    datasets: [
      { label: "Mesafe (cm)", data: mesafeler, borderColor: "#16a34a", backgroundColor: "#16a34a22", tension: 0.3 },
      { label: "Sıcaklık (°C)", data: sicakliklar, borderColor: "#f59e0b", backgroundColor: "#f59e0b22", tension: 0.3 },
      { label: "Basınç (hPa)", data: basinclar, borderColor: "#3b82f6", backgroundColor: "#3b82f622", tension: 0.3, yAxisID: "y2" }
    ]
  };

  const ayarlar = {
    responsive: true,
    scales: {
      y: { position: "left", title: { display: true, text: "Mesafe / Sıcaklık" } },
      y2: { position: "right", title: { display: true, text: "Basınç" }, grid: { drawOnChartArea: false } }
    }
  };

  if (grafik) {
    grafik.data = veriSetleri;
    grafik.update();
  } else {
    grafik = new Chart(document.getElementById("grafik"), { type: "line", data: veriSetleri, options: ayarlar });
  }
}

// Otomatik yenileme: sistem KAPALIYSA grafiği dondur, sadece kartları güncelle
async function otomatikYenile() {
  const veri = await sonVeriGetir();
  if (!veri) return;

  if (veri.durum === "KAPALI") {
    // Grafiği dondur, sadece kartları güncelle
    guncelleKartlar(veri);
    sonDurum = "KAPALI";
    return;
  }

  // Sistem AÇIK: tam yenile (kartlar + grafik)
  sonDurum = "ACIK";
  yenile();
}

// Sayfa açılınca bir kez tam yükle
yenile();
// Her 2 saniyede otomatik kontrol
setInterval(otomatikYenile, 500);
// ---- Servo kontrolü ----
const slider = document.getElementById("servo-slider");
const aciDegeri = document.getElementById("aci-degeri");

if (slider) {
  // Slider oynatıldıkça açıyı göster
  slider.addEventListener("input", () => {
    aciDegeri.textContent = slider.value;
  });
}

async function servoGonder() {
  const aci = slider.value;
  try {
    const cevap = await fetch(`${API_BASE}/servo/${aci}`);
    const sonuc = await cevap.json();
    console.log("Servo ayarlandı:", sonuc.aci);
  } catch (e) {
    alert("Servo komutu gönderilemedi.");
  }
}
