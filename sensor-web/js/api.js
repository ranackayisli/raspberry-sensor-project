// Anlık son veriyi çeker
async function sonVeriGetir() {
  try {
    const cevap = await fetch(`${API_BASE}/veri`);
    return await cevap.json();
  } catch (e) {
    console.error("Veri alınamadı:", e);
    return null;
  }
}

// Tüm geçmiş kayıtları çeker
async function gecmisGetir() {
  try {
    const cevap = await fetch(`${API_BASE}/gecmis`);
    return await cevap.json();
  } catch (e) {
    console.error("Geçmiş alınamadı:", e);
    return [];
  }
}