async function analizYukle() {
  const gecmis = await gecmisGetir();
  const kutu = document.getElementById("analiz-kartlar");

  if (!gecmis || gecmis.length < 2) {
    kutu.innerHTML = '<div class="kart"><div class="etiket">En az 2 kayıt gerekli. Butona birkaç kez basın.</div></div>';
    return;
  }

  const ilk = gecmis[0];
  const son = gecmis[gecmis.length - 1];

  // Dakika farkı
  const t1 = new Date(ilk.zaman.replace(" ", "T"));
  const t2 = new Date(son.zaman.replace(" ", "T"));
  let dk = (t2 - t1) / 60000;
  if (dk <= 0) dk = 1 / 60; // en az 1 saniye

  function degisim(ad, birim, v1, v2) {
    const fark = v2 - v1;
    const dakika = (fark / dk).toFixed(2);
    const yon = fark > 0 ? "↑" : (fark < 0 ? "↓" : "→");
    const renk = fark > 0 ? "#16a34a" : (fark < 0 ? "#ef4444" : "#64748b");
    return `
      <div class="kart">
        <div class="etiket">${ad}</div>
        <div class="deger" style="color:${renk}">${yon} ${dakika} <span class="birim">${birim}/dk</span></div>
        <div class="etiket" style="margin-top:8px">Toplam: ${fark.toFixed(1)} ${birim}</div>
      </div>`;
  }

  kutu.innerHTML =
    degisim("Sıcaklık", "°C", ilk.sicaklik, son.sicaklik) +
    degisim("Basınç", "hPa", ilk.basinc, son.basinc) +
    (ilk.mesafe >= 0 && son.mesafe >= 0 ? degisim("Mesafe", "cm", ilk.mesafe, son.mesafe) : "");
}

analizYukle();
setInterval(analizYukle, 2000);
