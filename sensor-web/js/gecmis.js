async function tabloYukle() {
  const gecmis = await gecmisGetir();
  const govde = document.getElementById("tablo-govde");

  if (!gecmis || gecmis.length === 0) {
    govde.innerHTML = '<tr><td colspan="5" class="bos-mesaj">Henüz kayıt yok. Butona basın.</td></tr>';
    return;
  }

  // En yeni üstte
  govde.innerHTML = gecmis.slice().reverse().map(k => `
    <tr>
      <td>${k.zaman}</td>
      <td class="${k.olay === 'ACILDI' ? 'etiket-acik' : 'etiket-kapali'}">${k.olay}</td>
      <td>${k.mesafe >= 0 ? k.mesafe : '-'}</td>
      <td>${k.sicaklik}</td>
      <td>${k.basinc}</td>
    </tr>
  `).join("");
}

tabloYukle();
setInterval(tabloYukle, 2000);
